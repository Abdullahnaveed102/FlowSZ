# FlowSZ

FlowSZ is an FSZ-inspired streaming FPGA compressor for error-bounded scientific
binary32 data. A sixteen-lane core combines power-of-two quantization, integer
anchors, block-local prediction, and parallel packing. The Alveo U280 integration
supports **1, 2, 4, and 8 complete compute units**, each with private HBM paths.

![FlowSZ architecture](docs/assets/architecture.png)

## Quick start

Python 3.10+ and a C++17 compiler are sufficient for the reference example and
software checks. No FPGA or third-party Python packages are required.

```bash
make example
make test
```

To use the reference codec from the command line:

```bash
python3 -m pip install ./software
flowsz compress input.f32 output.fsz2 --bound 0.001
flowsz decompress output.fsz2 reconstructed.f32
```

Files contain little-endian binary32 values; `--bound` is an absolute error bound.
The Python encoder is a correctness reference, not a throughput benchmark.

## Hardware

```bash
make hardware-test   # Chisel/Verilator regressions
make rtl             # Generate the registered core RTL
make sim             # U280 transport and complete-kernel simulation
```

See [hardware](docs/hardware.md) for dependencies and core-array generation,
[U280](docs/u280.md) for board builds and execution, and
[evaluation](docs/evaluation.md) for datasets and reproduction.

## Layout

| Directory | Contents |
|---|---|
| `hardware/` | Chisel core, multicore arrays, generated RTL, and tests |
| `software/` | Reference codec, C++ verification decoder, and examples |
| `platforms/u280/` | HBM wrappers, host applications, and build scripts |
| `evaluation/` | Experiment scripts, configurations, and recorded results |
| `docs/` | Architecture, interface, format, and usage |

The FPGA implements compression; decompression runs in software. Failed frames
must be discarded and handled by the caller. The stream format is independent
of the original GPU FSZ format; see [format](docs/format.md).
