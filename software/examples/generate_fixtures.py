#!/usr/bin/env python3
"""Generate small deterministic inputs and reference streams for RTL tests."""
import argparse
import json
import math
from pathlib import Path
import random
import struct
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from flowsz import encode_stream


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    rng = random.Random(2027)
    cases = {"zero": ([0.0], 0.5),
             "constant": ([1000.0] * 256, 0.5),
             "wave": ([1000 + 3*math.sin(i/16) for i in range(512)], 0.125),
             "tail": ([rng.uniform(-20, 20) for _ in range(777)], 0.01)}
    manifest = []
    for name, (values, bound) in cases.items():
        data = struct.pack(f"<{len(values)}f", *values)
        values = struct.unpack(f"<{len(values)}f", data)
        bound = struct.unpack("<f", struct.pack("<f", bound))[0]
        (args.output / f"{name}.input.f32").write_bytes(data)
        (args.output / f"{name}.expected.fsz2").write_bytes(encode_stream(values, bound))
        manifest.append({"name": name, "bound_bits": f"0x{struct.unpack('<I',struct.pack('<f',bound))[0]:08x}"})
    (args.output / "manifest.json").write_text(json.dumps(manifest, indent=2)+"\n")
    print(f"Generated {len(manifest)} fixtures in {args.output}")


if __name__ == "__main__":
    main()
