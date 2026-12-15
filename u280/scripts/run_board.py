#!/usr/bin/env python3
"""Benchmark complete binary32 fields on the U280 using range-relative bounds."""

import argparse
import hashlib
import json
import math
from pathlib import Path
import struct
import subprocess

BOARD = Path(__file__).resolve().parents[1]


def scan(path):
    """Return the value range, SHA-256 digest and number of input values."""
    digest = hashlib.sha256()
    low, high = math.inf, -math.inf
    count = 0
    with path.open("rb") as source:
        while data := source.read(1024 * 1024):
            if len(data) % 4:
                raise ValueError(f"incomplete binary32 input: {path}")
            digest.update(data)
            for (value,) in struct.iter_unpack("<f", data):
                if not math.isfinite(value):
                    raise ValueError(f"nonfinite input: {path}")
                low = min(low, value)
                high = max(high, value)
                count += 1
    if not count:
        raise ValueError(f"empty input: {path}")
    return high - low, digest.hexdigest(), count


def run_field(args, field, bounds):
    path = args.data_root / field["path"]
    span, checksum, count = scan(path)
    if checksum != field["sha256"] or count != field["values"]:
        raise ValueError(f"dataset identity mismatch: {path}")

    for relative in bounds:
        packed = struct.pack("<f", span * relative)
        bound = struct.unpack("<f", packed)[0]
        if not 2**-128 <= bound < 2**127:
            raise ValueError(f"unsupported absolute bound for {path}: {relative}")
        bits = struct.unpack("<I", packed)[0]
        command = [
            str(args.host), "--xclbin", str(args.xclbin), "--input", str(path),
            "--cores", str(args.cores), "--clock-mhz", str(args.clock_mhz),
            "--error-bound-bits", f"0x{bits:08x}", "--verify-all",
            "--values-per-frame", str(args.values_per_frame),
            "--frames-per-core", str(args.frames_per_core),
            "--iterations", str(args.iterations), "--device", str(args.device),
        ]
        result = subprocess.run(command, text=True, capture_output=True)
        name = f"{field['dataset']}_{field['field']}_{relative:g}"
        log = args.output / f"{name}.log"
        log.write_text(result.stdout + result.stderr)
        record = {
            "dataset": field["dataset"],
            "field": field["field"],
            "input_sha256": checksum,
            "relative_bound": relative,
            "absolute_bound": bound,
            "image": args.xclbin.name,
            "cores": args.cores,
            "clock_mhz": args.clock_mhz,
            "values_per_frame": args.values_per_frame,
            "frames_per_core": args.frames_per_core,
            "iterations": args.iterations,
            "returncode": result.returncode,
        }
        (args.output / f"{name}.json").write_text(json.dumps(record, indent=2) + "\n")
        if result.returncode:
            raise RuntimeError(f"board run failed, see {log}")
        print(result.stdout.strip(), flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data-root", type=Path, required=True)
    parser.add_argument("--xclbin", type=Path, required=True)
    parser.add_argument("--cores", type=int, choices=(1, 2, 4, 8), required=True)
    parser.add_argument("--clock-mhz", type=int, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--host", type=Path, default=BOARD / "build/flowsz_host")
    parser.add_argument("--manifest", type=Path, default=BOARD / "config/datasets.json")
    parser.add_argument("--dataset", choices=("exaalt", "hurricane", "nyx"))
    parser.add_argument("--values-per-frame", type=int, default=30720)
    parser.add_argument("--frames-per-core", type=int, default=64)
    parser.add_argument("--iterations", type=int, default=1)
    parser.add_argument("--device", type=int, default=0)
    args = parser.parse_args()
    if min(args.clock_mhz, args.iterations, args.frames_per_core) <= 0:
        parser.error("clock rate, iterations and frames per core must be positive")
    if args.values_per_frame <= 0 or args.values_per_frame % 256:
        parser.error("values per frame must be a positive multiple of 256")
    if args.device < 0:
        parser.error("device index must be nonnegative")

    try:
        manifest = json.loads(args.manifest.read_text())
        args.output.mkdir(parents=True, exist_ok=False)
        for field in manifest["fields"]:
            if args.dataset is None or field["dataset"] == args.dataset:
                run_field(args, field, manifest["relative_bounds"])
    except (OSError, ValueError, RuntimeError, OverflowError) as error:
        parser.exit(1, f"run_board: {error}\n")


if __name__ == "__main__":
    main()
