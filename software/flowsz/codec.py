"""Scalar FlowSZ reference codec and controlled coding experiments."""

from dataclasses import dataclass
import math
import struct
from typing import Iterable, List, Sequence, Tuple

from . import _arithmetic as arithmetic


MAGIC = b"FSZ2"
VERSION = 2
DATATYPE_FLOAT32 = 1
BLOCK_SIZE = arithmetic.BLOCK_SIZE
TILE_SIZE = arithmetic.TILE_SIZE
BLOCKS_PER_TILE = arithmetic.BLOCKS_PER_TILE
BLOCK_LOG2 = 5
TILE_LOG2 = 8

RATE_MASK = arithmetic.RATE_MASK
LZ2_FLAG = 0x80
ANCHOR_FLAG = 0x40
RAW_TILE_FLAG = 0x20

FLAG_PER_BLOCK_MODES = 1 << 0
FLAG_POWER2_QUANTIZER = 1 << 3
FLAG_STRICT_BOUND_CERTIFIED = 1 << 4
_FRAME_HEADER = struct.Struct("<4sBBBBIfII")
assert _FRAME_HEADER.size == 24

_INT32_MIN = -(1 << 31)
_INT32_MAX = (1 << 31) - 1
_UINT32_MAX = (1 << 32) - 1


class QuantizerOverflow(ValueError):
    """A value or bound is outside the supported quantization domain."""


@dataclass(frozen=True)
class CodecConfig:
    """Coding switches for the reference encoder and controlled ablations."""
    anchor: bool = True
    per_block_modes: bool = True


DEFAULT_CONFIG = CodecConfig()


@dataclass(frozen=True)
class CodecStats:
    n_elements: int
    requested_error_bound: float
    quantizer_error_bound: float
    compressed_bytes: int
    tiles: int
    anchored_tiles: int
    lz1_blocks: int
    lz2_blocks: int
    max_abs_error: float

    @property
    def compression_ratio(self) -> float:
        return (4.0 * self.n_elements) / self.compressed_bytes


@dataclass(frozen=True)
class _TilePlan:
    anchor_q: int
    orders: Tuple[int, ...]
    rates: Tuple[int, ...]
    residual_blocks: Tuple[Tuple[int, ...], ...]
    payload_bytes: int


def _float32_bits(value: float) -> int:
    return struct.unpack("<I", struct.pack("<f", arithmetic.float32(value)))[0]


def _float32_from_bits(bits: int) -> float:
    return struct.unpack("<f", struct.pack("<I", bits & _UINT32_MAX))[0]


def _power2_floor_float32(value: float) -> float:
    """Largest positive binary32 power of two not greater than ``value``."""

    checked = arithmetic._checked_error_bound(value)
    bits = _float32_bits(checked)
    exponent = (bits >> 23) & 0xFF
    fraction = bits & 0x7FFFFF
    if exponent:
        return _float32_from_bits(exponent << 23)
    # Positive subnormal.  Every set fraction bit is itself a binary32 power
    # of two; retain only the most significant one.
    return _float32_from_bits(1 << (fraction.bit_length() - 1))


def quantizer_error_bound(requested_error_bound: float) -> float:
    """Return the conservative power-of-two bound used by the hardware."""
    return _power2_floor_float32(requested_error_bound)


def _exact_power2_exponent(value: float) -> int:
    """Return k for an exact positive binary32 ``value == 2**k``."""

    checked = arithmetic._checked_error_bound(value)
    bits = _float32_bits(checked)
    exponent_field = (bits >> 23) & 0xFF
    fraction = bits & 0x7FFFFF
    if exponent_field:
        if fraction:
            raise ValueError("value is not an exact binary32 power of two")
        return exponent_field - 127
    if not fraction or fraction & (fraction - 1):
        raise ValueError("value is not an exact binary32 power of two")
    return fraction.bit_length() - 1 - 149


def quantize_power2_nearest_integer(value: float, requested_error_bound: float) -> int:
    """Quantize the exact binary32 value using nearest-even integer rounding.

    Scaling by a power of two preserves the significand. In-range integers
    remain exactly representable in binary32; reconstruction adds no rounding
    error. The supported bound and integer domains are checked explicitly.
    """

    original = arithmetic.float32(value)
    if not math.isfinite(original):
        raise ValueError("FlowSZ reference inputs must be finite float32 values")
    requested = arithmetic._checked_error_bound(requested_error_bound)
    effective = _power2_floor_float32(requested)
    bound_exponent = _exact_power2_exponent(effective)
    if bound_exponent < -128:
        raise ValueError("error bound produces a non-finite reciprocal precision")
    if bound_exponent > 126:
        raise ValueError("error bound produces a non-finite reconstruction step")

    significand, value_exponent, _ = arithmetic._finite_float32_parts(original)
    scaled_exponent = value_exponent - (bound_exponent + 1)
    if scaled_exponent >= 0:
        q = significand << scaled_exponent
    else:
        magnitude = arithmetic._round_shift_ties_even(abs(significand), -scaled_exponent)
        q = -magnitude if significand < 0 else magnitude
    if q < _INT32_MIN or q > _INT32_MAX:
        raise ValueError("quantized value is outside signed 32-bit range")

    if int(arithmetic.float32(q)) != q:
        raise AssertionError("nearest power-of-two q is not exactly binary32")
    reconstructed = _reconstruct_q(q, effective)
    if not math.isfinite(reconstructed):
        raise ValueError("quantized reconstruction is not finite")
    if not _within_bound(original, reconstructed, requested):
        raise AssertionError("nearest power-of-two quantization violated its proof")
    return q


def _reconstruct_q(q: int, quantizer_eb: float) -> float:
    step = arithmetic._fmul(arithmetic.float32(2.0), quantizer_eb)
    return arithmetic._fmadd(arithmetic.float32(q), step, arithmetic.float32(0.0))


def _within_bound(original: float, reconstructed: float, requested_eb: float) -> bool:
    # A subtraction of two binary32 values is exact in binary64, including
    # the complete normal/subnormal exponent range.
    return abs(float(original) - float(reconstructed)) <= float(requested_eb)


def _predict_all(quantized: Sequence[int], anchor_q: int, order: int) -> Tuple[int, ...]:
    shifted = [arithmetic._i32(q - anchor_q) for q in quantized]
    residuals = []
    for index, current in enumerate(shifted):
        previous_1 = shifted[index - 1] if index >= 1 else 0
        if order == 1:
            residual = arithmetic._i32(current - previous_1)
        else:
            previous_2 = shifted[index - 2] if index >= 2 else 0
            residual = arithmetic._i32(current - 2 * previous_1 + previous_2)
        residuals.append(residual)
    return tuple(residuals)


def _safe_rate(residuals: Sequence[int]) -> int:
    if any(value == _INT32_MIN for value in residuals):
        raise ValueError("FlowSZ sign-magnitude record cannot encode an INT_MIN residual")
    return arithmetic._block_rate(residuals)


def _balanced_lz2_anchors(q0: int, q1: int) -> Tuple[int, ...]:
    """Return deterministic minimax anchors for LZ2's first two residuals.

    Let ``d = q1-q0`` on the signed modular ring and ``a = q0-anchor``.
    The two anchor-dependent residuals are ``a`` and ``d-a``.  The floor and
    ceiling halves of signed ``d`` minimize their maximum magnitude.
    """

    d = arithmetic._i32(q1 - q0)
    floor_half = d // 2
    ceil_half = d - floor_half
    candidates = []
    for first_residual in (floor_half, ceil_half):
        anchor = arithmetic._i32(q0 - first_residual)
        if anchor not in candidates:
            candidates.append(anchor)
    return tuple(candidates)


def _plan_for_anchor(
    quantized: Sequence[int], anchor_q: int, *, per_block_modes: bool
) -> _TilePlan:
    by_order = {order: _predict_all(quantized, anchor_q, order) for order in (1, 2)}
    block_residuals = {}
    block_rates = {}
    for order in (1, 2):
        for block in range(BLOCKS_PER_TILE):
            start = block * BLOCK_SIZE
            residuals = tuple(by_order[order][start : start + BLOCK_SIZE])
            try:
                rate = _safe_rate(residuals)
            except ValueError:
                rate = None
            block_residuals[(order, block)] = residuals
            block_rates[(order, block)] = rate

    orders: List[int] = []
    rates: List[int] = []
    chosen_residuals: List[Tuple[int, ...]] = []

    if per_block_modes:
        for block in range(BLOCKS_PER_TILE):
            choices = []
            for order in (1, 2):
                rate = block_rates[(order, block)]
                if rate is not None:
                    choices.append((arithmetic._block_cost(rate), order, rate))
            if not choices:
                raise ValueError(f"both predictors produce INT_MIN in block {block}")
            _, order, rate = min(choices)  # cost tie deliberately prefers LZ1
            orders.append(order)
            rates.append(rate)
            chosen_residuals.append(block_residuals[(order, block)])
    else:
        choices = []
        for order in (1, 2):
            order_rates = tuple(block_rates[(order, block)] for block in range(BLOCKS_PER_TILE))
            if all(rate is not None for rate in order_rates):
                cost = sum(arithmetic._block_cost(rate) for rate in order_rates)
                choices.append((cost, order, order_rates))
        if not choices:
            raise ValueError("both tile predictors produce an INT_MIN residual")
        _, order, selected_rates = min(choices)
        for block, rate in enumerate(selected_rates):
            orders.append(order)
            rates.append(rate)
            chosen_residuals.append(block_residuals[(order, block)])

    payload_bytes = sum(arithmetic._block_cost(rate) for rate in rates)
    if anchor_q != 0:
        payload_bytes += 4
    return _TilePlan(
        anchor_q=anchor_q,
        orders=tuple(orders),
        rates=tuple(rates),
        residual_blocks=tuple(chosen_residuals),
        payload_bytes=payload_bytes,
    )


def plan_tile(
    quantized: Sequence[int], *, anchor: bool = True, per_block_modes: bool = True
) -> _TilePlan:
    """Choose the minimum-byte no-anchor/LZ1-anchor/LZ2-anchor tile plan."""

    if len(quantized) != TILE_SIZE:
        raise ValueError("FlowSZ tile planning requires exactly 256 quantized values")

    anchor_candidates = [0]
    if anchor:
        anchor_candidates.append(quantized[0])  # LZ1 analytic optimum
        anchor_candidates.extend(_balanced_lz2_anchors(quantized[0], quantized[1]))

    plans = []
    seen = set()
    for priority, anchor_q in enumerate(anchor_candidates):
        anchor_q = arithmetic._i32(anchor_q)
        if anchor_q in seen:
            continue
        seen.add(anchor_q)
        try:
            plan = _plan_for_anchor(
                quantized, anchor_q, per_block_modes=per_block_modes
            )
        except ValueError:
            continue
        # Headers are fixed eight bytes, so only payload affects tile choice.
        # Candidate order gives deterministic ties: no anchor, q0, LZ2 floor,
        # then LZ2 ceil.
        plans.append((plan.payload_bytes, priority, plan))
    if not plans:
        raise ValueError("no FlowSZ predictor/anchor candidate is encodable")
    return min(plans)[2]


def _encode_tile(quantized: Sequence[int], config: CodecConfig) -> Tuple[bytes, _TilePlan]:
    plan = plan_tile(
        quantized, anchor=config.anchor, per_block_modes=config.per_block_modes
    )
    header = bytearray(plan.rates)
    if config.per_block_modes:
        for block, order in enumerate(plan.orders):
            if order == 2:
                header[block] |= LZ2_FLAG
    elif plan.orders[0] == 2:
        header[0] |= LZ2_FLAG
    if plan.anchor_q != 0:
        header[0] |= ANCHOR_FLAG
    output = bytearray(header)
    if plan.anchor_q != 0:
        output.extend(struct.pack("<i", plan.anchor_q))
    for block, rate in enumerate(plan.rates):
        output.extend(arithmetic._encode_residual_block(plan.residual_blocks[block], rate))

    return bytes(output), plan


def encode_with_stats(
    values: Iterable[float], requested_error_bound: float, config: CodecConfig = DEFAULT_CONFIG
) -> Tuple[bytes, CodecStats]:
    """Encode finite binary32 values with the hardware's quantization rules."""
    original = [arithmetic.float32(value) for value in values]
    if not original or len(original) > 1057222656:
        raise ValueError("frame length is outside the supported domain")
    if any(not math.isfinite(value) for value in original):
        raise ValueError("input must contain only finite binary32 values")
    requested = arithmetic._checked_error_bound(requested_error_bound)
    effective = quantizer_error_bound(requested)
    exponent = _exact_power2_exponent(effective)
    if not -128 <= exponent <= 126:
        raise QuantizerOverflow("effective bound exponent is outside [-128, 126]")
    tiles = (len(original) + TILE_SIZE - 1) // TILE_SIZE
    padded = original + [0.0] * (tiles * TILE_SIZE - len(original))
    encoded = []
    anchored = first = second = 0
    max_error = 0.0
    for tile in range(tiles):
        values = padded[tile * TILE_SIZE:(tile + 1) * TILE_SIZE]
        quantized = [quantize_power2_nearest_integer(value, requested) for value in values]
        payload, plan = _encode_tile(quantized, config)
        encoded.append(payload)
        anchored += int(plan.anchor_q != 0)
        first += plan.orders.count(1)
        second += plan.orders.count(2)
        max_error = max(max_error, max(abs(value - _reconstruct_q(q, effective))
                                      for value, q in zip(values, quantized)))
    flags = FLAG_POWER2_QUANTIZER | FLAG_STRICT_BOUND_CERTIFIED
    if config.per_block_modes:
        flags |= FLAG_PER_BLOCK_MODES
    header = _FRAME_HEADER.pack(MAGIC, VERSION, DATATYPE_FLOAT32, TILE_LOG2,
                                BLOCK_LOG2, len(original), requested, tiles, flags)
    stream = header + b"".join(encoded)
    stats = CodecStats(len(original), requested, effective, len(stream), tiles,
                       anchored, first, second, max_error)
    return stream, stats


def encode_stream(
    values: Iterable[float], requested_error_bound: float, config: CodecConfig = CodecConfig()
) -> bytes:
    return encode_with_stats(values, requested_error_bound, config)[0]


def _read_exact(stream: bytes, cursor: int, size: int, what: str) -> Tuple[bytes, int]:
    end = cursor + size
    if end > len(stream):
        raise ValueError(f"FlowSZ stream ends inside {what}")
    return stream[cursor:end], end


def decode_stream(stream: bytes, *, strict: bool = True) -> List[float]:
    """Decode a self-contained FlowSZ stream."""

    if len(stream) < _FRAME_HEADER.size:
        raise ValueError("FlowSZ stream is shorter than its frame header")
    (
        magic,
        version,
        datatype,
        tile_log2,
        block_log2,
        n_elements,
        requested_eb,
        num_tiles,
        frame_flags,
    ) = _FRAME_HEADER.unpack_from(stream)
    if magic != MAGIC:
        raise ValueError("not an FlowSZ stream")
    if version != VERSION:
        raise ValueError(f"unsupported FlowSZ stream version {version}")
    if datatype != DATATYPE_FLOAT32:
        raise ValueError("FlowSZ stream datatype is not float32")
    if tile_log2 != TILE_LOG2 or block_log2 != BLOCK_LOG2:
        raise ValueError("unsupported FlowSZ tile or block size")
    if n_elements == 0:
        raise ValueError("FlowSZ stream declares an empty input")
    expected_tiles = (n_elements + TILE_SIZE - 1) // TILE_SIZE
    if num_tiles != expected_tiles:
        raise ValueError("FlowSZ tile count does not match the element count")
    if frame_flags not in (0x18, 0x19):
        raise ValueError("unsupported FlowSZ feature flags")
    requested_eb = arithmetic._checked_error_bound(requested_eb)
    quantizer_eb = (
        _power2_floor_float32(requested_eb)
        if frame_flags & FLAG_POWER2_QUANTIZER
        else requested_eb
    )

    if not -128 <= _exact_power2_exponent(quantizer_eb) <= 126:
        raise ValueError("effective bound exponent is outside [-128, 126]")

    cursor = _FRAME_HEADER.size
    output: List[float] = []
    step = arithmetic._fmul(arithmetic.float32(2.0), quantizer_eb)
    per_block_modes = bool(frame_flags & FLAG_PER_BLOCK_MODES)

    for tile in range(num_tiles):
        raw_header, cursor = _read_exact(stream, cursor, BLOCKS_PER_TILE, "tile header")
        if strict:
            for block, byte in enumerate(raw_header[1:], start=1):
                if byte & 0x60:
                    raise ValueError(
                        f"tile {tile} block {block} sets reserved header bits 6:5"
                    )

        anchor_present = bool(raw_header[0] & ANCHOR_FLAG)
        raw_present = bool(raw_header[0] & RAW_TILE_FLAG)
        if raw_present:
            raise ValueError("raw-tile mode is not supported")

        anchor_q = 0
        if anchor_present:
            raw_anchor, cursor = _read_exact(stream, cursor, 4, "tile anchor")
            anchor_q = struct.unpack("<i", raw_anchor)[0]

        rates = tuple(byte & RATE_MASK for byte in raw_header)
        if per_block_modes:
            orders = tuple(2 if byte & LZ2_FLAG else 1 for byte in raw_header)
        else:
            tile_order = 2 if raw_header[0] & LZ2_FLAG else 1
            if strict and any(byte & LZ2_FLAG for byte in raw_header[1:]):
                raise ValueError("tile-wide predictor stream sets a per-block mode bit")
            orders = (tile_order,) * BLOCKS_PER_TILE

        shifted_q: List[int] = []
        previous_1 = 0
        previous_2 = 0
        for block, (rate, order) in enumerate(zip(rates, orders)):
            size = arithmetic._block_cost(rate)
            record, cursor = _read_exact(stream, cursor, size, "residual record")
            residuals = arithmetic._decode_residual_block(record, rate)
            for residual in residuals:
                if order == 2:
                    current = arithmetic._i32(2 * previous_1 - previous_2 + residual)
                else:
                    current = arithmetic._i32(previous_1 + residual)
                previous_2 = previous_1
                previous_1 = current
                shifted_q.append(current)

        tile_output = []
        for shifted in shifted_q:
            q = arithmetic._i32(shifted + anchor_q)
            q_float = arithmetic.float32(q)
            if int(q_float) != q:
                raise ValueError("decoded integer is not exactly representable in binary32")
            reconstructed = arithmetic._fmadd(q_float, step, 0.0)
            if not math.isfinite(reconstructed):
                raise ValueError("nonfinite reconstruction")
            tile_output.append(reconstructed)

        output.extend(tile_output)

    if cursor != len(stream):
        raise ValueError("FlowSZ stream has trailing bytes")
    return output[:n_elements]


__all__ = [
    "MAGIC",
    "VERSION",
    "DATATYPE_FLOAT32",
    "BLOCK_SIZE",
    "TILE_SIZE",
    "BLOCKS_PER_TILE",
    "FLAG_PER_BLOCK_MODES",
    "FLAG_POWER2_QUANTIZER",
    "FLAG_STRICT_BOUND_CERTIFIED",
    "CodecConfig",
    "DEFAULT_CONFIG",
    "QuantizerOverflow",
    "CodecStats",
    "quantizer_error_bound",
    "quantize_power2_nearest_integer",
    "plan_tile",
    "encode_stream",
    "encode_with_stats",
    "decode_stream",
]
