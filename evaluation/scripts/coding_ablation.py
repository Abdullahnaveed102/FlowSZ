#!/usr/bin/env python3
"""Compare encoded sizes while holding quantization and framing fixed."""
import argparse
from pathlib import Path
import struct
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"software"))
from flowsz.codec import CodecConfig, encode_stream


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input",type=Path)
    parser.add_argument("--bound",type=float,required=True)
    parser.add_argument("--frame-values",type=int,default=30720)
    args=parser.parse_args()
    if args.frame_values<=0: parser.error("frame size must be positive")
    configs={"flowsz":CodecConfig(),"tile_predictor":CodecConfig(per_block_modes=False),
             "no_anchor":CodecConfig(anchor=False)}
    sizes={name:0 for name in configs}; values=0
    with args.input.open("rb") as source:
        while data:=source.read(4*args.frame_values):
            if len(data)%4: raise ValueError("incomplete binary32 input")
            frame=struct.unpack(f"<{len(data)//4}f",data); values+=len(frame)
            for name,config in configs.items(): sizes[name]+=len(encode_stream(frame,args.bound,config))
    if not values: raise ValueError("empty input")
    print("mode\tinput_bytes\tencoded_bytes\tcompression_ratio")
    for name,size in sizes.items(): print(f"{name}\t{values*4}\t{size}\t{values*4/size:.6f}")


if __name__=="__main__": main()
