#!/usr/bin/env python3
"""Compress a sine wave and check the error of every reconstructed value."""

import math
from pathlib import Path
import struct
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from flowsz import decode_stream, encode_stream


def binary32(value):
    return struct.unpack("<f", struct.pack("<f", value))[0]


def main():
    values = [binary32(10 * math.sin(i / 16)) for i in range(1025)]
    bound = binary32(0.01)
    encoded = encode_stream(values, bound)
    reconstructed = decode_stream(encoded)
    if len(reconstructed) != len(values):
        raise ValueError("decoded length differs from the input length")
    error = max(abs(a - b) for a, b in zip(values, reconstructed))
    if error > bound:
        raise ValueError(f"maximum error {error} exceeds the requested bound {bound}")
    print(f"Input values       {len(values)}")
    print(f"Encoded bytes      {len(encoded)}")
    print(f"Compression ratio  {4 * len(values) / len(encoded):.2f}")
    print(f"Maximum error      {error:.6g} (bound {bound:.6g})")


if __name__ == "__main__":
    main()
