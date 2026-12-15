"""Encode and decode individual FlowSZ frames."""

import argparse
from pathlib import Path
import struct

from . import decode_stream, encode_stream


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    encode = commands.add_parser("compress", help="compress a little-endian binary32 file")
    decode = commands.add_parser("decompress", help="reconstruct a little-endian binary32 file")
    for command in (encode, decode):
        command.add_argument("input", type=Path, help="source file")
        command.add_argument("output", type=Path, help="destination file")
    encode.add_argument(
        "--bound", type=float, required=True, help="maximum absolute error per value"
    )
    args = parser.parse_args()
    try:
        data = args.input.read_bytes()
        if args.command == "compress":
            if not data or len(data) % 4:
                raise ValueError("input must contain complete binary32 values")
            result = encode_stream(struct.unpack(f"<{len(data) // 4}f", data), args.bound)
        else:
            values = decode_stream(data)
            result = struct.pack(f"<{len(values)}f", *values)
        args.output.write_bytes(result)
        print(f"{len(data)} input bytes -> {len(result)} output bytes")
    except (OSError, ValueError, OverflowError) as error:
        parser.exit(1, f"flowsz: {error}\n")


if __name__ == "__main__":
    main()
