#!/usr/bin/env python3
"""Generate binary32 samples and compare the kernel with the Python encoder."""

import argparse
import json
import math
from pathlib import Path
import random
import struct
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "software"))

from flowsz import encode_stream


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--testbench", type=Path, help="run the compiled kernel test")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    rng = random.Random(2027)
    cases = {
        "zero": ([0.0], 0.5),
        "constant": ([1000.0] * 256, 0.5),
        "wave": ([1000 + 3 * math.sin(i / 16) for i in range(512)], 0.125),
        "tail": ([rng.uniform(-20, 20) for _ in range(777)], 0.01),
    }
    manifest = []
    for name, (values, bound) in cases.items():
        source = args.output / f"{name}.input.f32"
        expected = args.output / f"{name}.expected.fsz2"
        source.write_bytes(struct.pack(f"<{len(values)}f", *values))
        expected.write_bytes(encode_stream(values, bound))
        bits = struct.unpack("<I", struct.pack("<f", bound))[0]
        bound_bits = f"0x{bits:08x}"
        manifest.append({"name": name, "bound_bits": bound_bits})
        if args.testbench:
            # Four frames exercise both buffers twice.
            subprocess.run([args.testbench, source, expected, bound_bits, "4"], check=True)
    (args.output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
