#!/usr/bin/env python3
"""Run complete-field validation at the configured relative error bounds."""
import argparse
import hashlib
import json
import math
from pathlib import Path
import struct
import subprocess

ROOT = Path(__file__).resolve().parents[2]


def scan(path):
    digest = hashlib.sha256(); low = math.inf; high = -math.inf; count = 0
    with path.open("rb") as source:
        while data := source.read(1024*1024):
            if len(data) % 4: raise ValueError(f"incomplete binary32 input: {path}")
            digest.update(data)
            for (value,) in struct.iter_unpack("<f",data):
                if not math.isfinite(value): raise ValueError(f"nonfinite input: {path}")
                low = min(low,value); high = max(high,value); count += 1
    if not count: raise ValueError(f"empty input: {path}")
    return high-low, digest.hexdigest(), count


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data-root",type=Path,required=True)
    parser.add_argument("--xclbin",type=Path,required=True)
    parser.add_argument("--cores",type=int,choices=(1,2,4,8),required=True)
    parser.add_argument("--clock-mhz",type=int,required=True)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--host",type=Path,default=ROOT/"platforms/u280/build/flowsz_host")
    parser.add_argument("--manifest",type=Path,default=ROOT/"evaluation/configs/datasets.json")
    parser.add_argument("--dataset",choices=("exaalt","hurricane","nyx"))
    parser.add_argument("--values-per-frame",type=int,default=30720)
    parser.add_argument("--frames-per-core",type=int,default=64)
    parser.add_argument("--iterations",type=int,default=1)
    parser.add_argument("--device",type=int,default=0)
    args = parser.parse_args()
    if args.clock_mhz<=0 or args.iterations<=0: parser.error("clock and iterations must be positive")
    args.output.mkdir(parents=True,exist_ok=False)
    manifest = json.loads(args.manifest.read_text())
    for field in manifest["fields"]:
        if args.dataset and field["dataset"]!=args.dataset: continue
        path=args.data_root/field["path"]
        span,checksum,count=scan(path)
        if checksum!=field["sha256"] or count!=field["values"]:
            raise ValueError(f"dataset identity mismatch: {path}")
        for relative in manifest["relative_bounds"]:
            bound=struct.unpack("<f",struct.pack("<f",span*relative))[0]
            if bound<=0 or not math.isfinite(bound): raise ValueError("relative bound is not representable")
            bits=struct.unpack("<I",struct.pack("<f",bound))[0]
            command=[str(args.host),"--xclbin",str(args.xclbin),"--input",str(path),
                     "--cores",str(args.cores),"--clock-mhz",str(args.clock_mhz),
                     "--error-bound-bits",f"0x{bits:08x}","--verify-all",
                     "--values-per-frame",str(args.values_per_frame),"--frames-per-core",str(args.frames_per_core),
                     "--iterations",str(args.iterations),"--device",str(args.device)]
            result=subprocess.run(command,text=True,capture_output=True)
            name=f"{field['dataset']}_{field['field']}_{relative:g}"
            (args.output/(name+".log")).write_text(result.stdout+result.stderr)
            record={"dataset":field["dataset"],"field":field["field"],"relative_bound":relative,
                    "absolute_bound":bound,"input_sha256":checksum,"command":command,"returncode":result.returncode}
            (args.output/(name+".json")).write_text(json.dumps(record,indent=2)+"\n")
            if result.returncode: raise RuntimeError(f"board run failed: {name}")
            print(result.stdout.strip(),flush=True)


if __name__=="__main__": main()
