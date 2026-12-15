# FlowSZ

FlowSZ is a streaming FPGA compressor for single-precision (IEEE 754 binary32)
scientific data. For every successfully encoded frame, the absolute error
of each reconstructed value stays within the user-specified bound.

## Quick start

From the repository root, run the [Python example](software/examples/roundtrip.py)
to compress a sine wave, decode it and check all 1,025 values. You need GNU
Make and Python 3.10 or later. The example uses only the standard library.

```bash
make example
```

The example produces a 580-byte frame. The maximum absolute error is about
0.00781, below the requested bound of 0.01.

## Repository guide

| Directory | Contents | First command |
| --- | --- | --- |
| [hardware/](hardware/README.md) | [Verilog core](hardware/rtl/FlowSZCore.v), Chisel source and tests for one or more cores | `make hardware-test` |
| [software/](software/README.md) | Python encoder and decoder, C++ verifier and [stream format](software/FORMAT.md) | `make test` |
| [u280/](u280/README.md) | Alveo U280 kernel, memory interfaces, host programs and board configurations | `make sim` |

All three checks run from the repository root without an FPGA. Each guide
lists the tools required for that check.

## Architecture

A core accepts up to 16 values per cycle. It quantizes the input and compares
two predictors for each 32-value block. The packer encodes the residuals of
the selected predictor and the writer places each record at its final address.
After eight blocks, the writer fills in the reserved tile header. This lets
the core process each input value once.

![FlowSZ compression pipeline and the grouped reduction used to select a predictor](hardware/architecture.png)

FlowSZ builds on [FSZ](https://arxiv.org/abs/2607.15413) and uses a distinct
stream format. See [acknowledgments and dependencies](THIRD_PARTY_NOTICES.md).

## License and acknowledgment

FlowSZ is part of the [SZ compression framework](https://github.com/szcompressor).
The [BSD 3-Clause License](LICENSE) covers FlowSZ's original software and
FPGA design sources.

This product includes software produced by UChicago Argonne, LLC under
Contract No. DE-AC02-06CH11357 with the Department of Energy.
