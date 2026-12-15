# Reference software

The [Python codec](flowsz/codec.py) encodes and decodes one FlowSZ frame at a
time. The [C++ verifier](decoder/flowsz_decoder.cpp) independently reconstructs
the frame and checks each value against the original input.

## Run the example and tests

Run the commands in this guide from the repository root in Bash. The example
requires GNU Make and Python 3.10 or later. The tests also require a C++17
compiler. The build uses `g++` by default. Set `CXX` to select another compiler.

```bash
make example   # Compress and reconstruct a sine wave
make test      # Build the C++ verifier and run the software tests
```

The [example](examples/roundtrip.py) reports the compressed size, compression
ratio and maximum error. The tests check the encoded bytes against a reference
frame and cover rounding, invalid inputs and malformed streams.

## Compress and verify a file

Use Python's `venv` and `pip` to install the [command-line tool](pyproject.toml),
then build the verifier. If a virtual environment is already active, skip
the first two commands.

```bash
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install ./software
make decoder
```

In the same shell, compress the [512-value sample](../hardware/src/test/resources/flowsz/sample.input.f32)
with an absolute error bound of 0.125. Input files contain little-endian
binary32 values without a header.

```bash
sample=hardware/src/test/resources/flowsz/sample.input.f32
flowsz compress "$sample" software/build/sample.fsz2 --bound 0.125
flowsz decompress software/build/sample.fsz2 software/build/restored.f32

# Independently decode the frame and check it against the original sample.
software/build/verify_frame "$sample" software/build/sample.fsz2 0x3e000000
```

The sample produces a 384-byte [frame](FORMAT.md) and a 2,048-byte
reconstruction. The verifier takes the bound as a binary32 bit pattern,
so `0x3e000000` represents 0.125. Look for `PASS`, `values=512` and
`violations=0`.
