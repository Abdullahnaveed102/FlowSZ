# FlowSZ

[![FlowSZ v1.0.0 on Zenodo](https://zenodo.org/badge/DOI/10.5281/zenodo.25415470.svg)](https://doi.org/10.5281/zenodo.25415470)

FlowSZ is a streaming FPGA compressor for single-precision (IEEE 754 binary32)
scientific data. For every successfully encoded frame, the absolute error
of each reconstructed value stays within the user-specified bound.

## Quick start

Run the [Python example](software/examples/roundtrip.py) from the repository
root with GNU Make and Python 3.10 or later. It uses only the standard library.

```bash
make example
```

The example compresses 1,025 sine wave samples into a 580-byte frame, then
decodes it and checks every value. The maximum absolute error is about
0.00781, below the requested bound of 0.01. To try your own data, follow
the [file compression example](software/README.md#compress-and-verify-a-file).

## Repository guide

| Directory | Contents | First command |
| --- | --- | --- |
| [hardware/](hardware/README.md) | [Verilog core](hardware/rtl/FlowSZCore.v), Chisel source and simulation tests | `make hardware-test` |
| [software/](software/README.md) | Python encoder and decoder, C++ verifier and [stream format](software/FORMAT.md) | `make test` |
| [u280/](u280/README.md) | Alveo U280 kernel, host programs and configurations for 1, 2, 4 and 8 cores | `make sim` |

All three checks run from the repository root without an FPGA. Each guide
lists the tools required for that check.

## Architecture

Each core quantizes up to 16 values per cycle. It uses the first 32 values
of each 256-value tile to select an optional integer offset (the anchor).
For each 32-value block, the core chooses between first- and second-order
prediction and packs the residuals into bit planes. The writer places each
record at its final address and fills in the reserved tile header after the
eighth block. The core reads each input value once.

![FlowSZ compression pipeline and the grouped reduction used to select a predictor](hardware/architecture.png)

FlowSZ builds on [FSZ](https://arxiv.org/abs/2607.15413) and uses a distinct
stream format. See [acknowledgments and dependencies](THIRD_PARTY_NOTICES.md).

## License and acknowledgment

FlowSZ is part of the [SZ compression framework](https://github.com/szcompressor).
The [BSD 3-Clause License](LICENSE) covers FlowSZ's original software and
FPGA design sources.

This product includes software produced by UChicago Argonne, LLC under
Contract No. DE-AC02-06CH11357 with the Department of Energy.
