#!/usr/bin/env python3
"""Run a deterministic binary32 round trip without FPGA hardware."""
import math
from pathlib import Path
import struct
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from flowsz import encode_stream, decode_stream

values = [struct.unpack("<f", struct.pack("<f", math.sin(i / 16) * 10))[0]
          for i in range(1025)]
bound = struct.unpack("<f", struct.pack("<f", 0.01))[0]
encoded = encode_stream(values, bound)
reconstructed = decode_stream(encoded)
error = max(abs(a - b) for a, b in zip(values, reconstructed))
assert len(reconstructed) == len(values) and error <= bound
print(f"{len(values)} values; {len(encoded)} encoded bytes; "
      f"CR={4*len(values)/len(encoded):.2f}; max error={error:.6g} <= {bound:.6g}")
