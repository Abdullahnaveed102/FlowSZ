"""Exact binary32 arithmetic and sign/magnitude bit-plane primitives."""

import math
import struct
from typing import List, Sequence, Tuple

BLOCK_SIZE = 32
BLOCKS_PER_TILE = 8
TILE_SIZE = 256
RATE_MASK = 0x1f
_INT32_MIN = -(1 << 31)
_INT32_MAX = (1 << 31) - 1
_UINT32_MASK = (1 << 32) - 1

def float32(value: float) -> float:
    """Round *value* to IEEE-754 binary32 using round-to-nearest-even."""

    try:
        return struct.unpack("<f", struct.pack("<f", value))[0]
    except (OverflowError, struct.error) as exc:
        raise ValueError("value is not representable as float32") from exc


def _fmul(a: float, b: float) -> float:
    return float32(float(a) * float(b))


def _float32_from_bits(bits: int) -> float:
    return struct.unpack("<f", struct.pack("<I", bits & _UINT32_MASK))[0]

def _finite_float32_parts(value: float) -> Tuple[int, int, bool]:
    """Return signed significand, power-of-two exponent, and sign bit."""

    bits = struct.unpack("<I", struct.pack("<f", float32(value)))[0]
    negative = bool(bits >> 31)
    exponent_field = (bits >> 23) & 0xFF
    fraction = bits & 0x7FFFFF
    if exponent_field == 0xFF:
        raise ValueError("exact binary32 arithmetic requires finite operands")
    if exponent_field == 0:
        significand = fraction
        exponent = -149
    else:
        significand = (1 << 23) | fraction
        exponent = exponent_field - 127 - 23
    if negative:
        significand = -significand
    return significand, exponent, negative

def _round_shift_ties_even(value: int, shift: int) -> int:
    """Round a nonnegative integer right by *shift* bits, ties to even."""

    if shift <= 0:
        return value << (-shift)
    quotient = value >> shift
    remainder = value - (quotient << shift)
    halfway = 1 << (shift - 1)
    if remainder > halfway or (remainder == halfway and quotient & 1):
        quotient += 1
    return quotient

def _round_exact_binary32(value: int, exponent: int) -> float:
    """Round the exact number ``value * 2**exponent`` to binary32."""

    if value == 0:
        return 0.0
    sign_bit = 0x80000000 if value < 0 else 0
    magnitude = abs(value)
    top_exponent = magnitude.bit_length() - 1 + exponent

    if top_exponent < -126:
        subnormal_shift = exponent + 149
        if subnormal_shift >= 0:
            significand = magnitude << subnormal_shift
        else:
            significand = _round_shift_ties_even(magnitude, -subnormal_shift)
        if significand == 0:
            return _float32_from_bits(sign_bit)
        if significand < (1 << 23):
            return _float32_from_bits(sign_bit | significand)
        # Rounding a largest subnormal can produce the smallest normal.
        if significand == (1 << 23):
            return _float32_from_bits(sign_bit | (1 << 23))
        raise AssertionError("subnormal rounding produced an impossible significand")

    shift = magnitude.bit_length() - 24
    significand = _round_shift_ties_even(magnitude, shift)
    rounded_exponent = top_exponent
    if significand == (1 << 24):
        significand >>= 1
        rounded_exponent += 1
    if rounded_exponent > 127:
        return _float32_from_bits(sign_bit | 0x7F800000)
    exponent_field = rounded_exponent + 127
    fraction = significand & 0x7FFFFF
    return _float32_from_bits(sign_bit | (exponent_field << 23) | fraction)

def _fmadd(a: float, b: float, c: float) -> float:
    """Compute binary32 fused multiply-add with one nearest-even rounding.

    Integer significands preserve the exact product and sum before rounding.
    """

    a_significand, a_exponent, a_negative = _finite_float32_parts(a)
    b_significand, b_exponent, b_negative = _finite_float32_parts(b)
    c_significand, c_exponent, c_negative = _finite_float32_parts(c)

    product = a_significand * b_significand
    product_exponent = a_exponent + b_exponent
    common_exponent = min(product_exponent, c_exponent)
    exact_sum = (
        (product << (product_exponent - common_exponent))
        + (c_significand << (c_exponent - common_exponent))
    )
    if exact_sum == 0:
        product_negative = a_negative ^ b_negative
        # Under round-to-nearest, an exact cancellation is +0.  The sole -0
        # case is adding two negative zero terms.
        if product == 0 and c_significand == 0 and product_negative and c_negative:
            return _float32_from_bits(0x80000000)
        return 0.0
    return _round_exact_binary32(exact_sum, common_exponent)

def _i32(value: int) -> int:
    value &= _UINT32_MASK
    return value if value <= _INT32_MAX else value - (1 << 32)

def _abs_i32(value: int) -> int:
    # CUDA integer arithmetic wraps for the INT_MIN corner used here.
    return _i32(-value) if value < 0 else value


def _checked_error_bound(abs_error_bound: float) -> float:
    eb = float32(abs_error_bound)
    if not math.isfinite(eb) or not eb > 0.0:
        raise ValueError("absolute error bound must be a finite positive float32")
    return eb

def _block_rate(residuals: Sequence[int]) -> int:
    maximum = 0
    for residual in residuals:
        magnitude = _abs_i32(residual)
        maximum = maximum if maximum > magnitude else magnitude
    rate = (maximum & _UINT32_MASK).bit_length()
    return min(rate, RATE_MASK)

def _block_cost(rate: int) -> int:
    return 0 if rate == 0 else 4 + 4 * rate

def _encode_residual_block(residuals: Sequence[int], rate: int) -> bytes:
    if len(residuals) != BLOCK_SIZE:
        raise ValueError("a residual block must contain exactly 32 values")
    if rate == 0:
        return b""

    signs = 0
    magnitudes: List[int] = []
    for index, residual in enumerate(residuals):
        if residual < 0:
            signs |= 1 << (31 - index)
        magnitudes.append(_abs_i32(residual))

    encoded = bytearray(signs.to_bytes(4, byteorder="big", signed=False))
    for bit in range(rate):
        for group in range(4):
            packed = 0
            for within_group in range(8):
                element = group * 8 + within_group
                packed |= ((magnitudes[element] >> bit) & 1) << (7 - within_group)
            encoded.append(packed)
    return bytes(encoded)

def _decode_residual_block(encoded: bytes, rate: int) -> List[int]:
    if rate == 0:
        if encoded:
            raise ValueError("a rate-zero block must have an empty record")
        return [0] * BLOCK_SIZE
    expected = 4 + 4 * rate
    if len(encoded) != expected:
        raise ValueError("residual record has the wrong length")

    signs = int.from_bytes(encoded[:4], byteorder="big", signed=False)
    magnitudes = [0] * BLOCK_SIZE
    cursor = 4
    for bit in range(rate):
        for group in range(4):
            packed = encoded[cursor]
            cursor += 1
            for within_group in range(8):
                element = group * 8 + within_group
                magnitudes[element] |= ((packed >> (7 - within_group)) & 1) << bit

    residuals = []
    for index, magnitude in enumerate(magnitudes):
        residuals.append(-magnitude if signs & (1 << (31 - index)) else magnitude)
    return residuals

