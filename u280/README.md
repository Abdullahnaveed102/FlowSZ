# Alveo U280

Each [kernel](rtl/FlowSZKernel.sv) contains one FlowSZ core, two input readers
and two output buffers. The readers fetch even and odd 512-bit beats from
separate high-bandwidth memory (HBM) pseudochannels. One output buffer drains
to HBM while the other collects the next frame. Each compute unit includes
the entire kernel and its memory connections.

![U280 data paths, overlapping frame capture and output transfers, and the placement of eight compute units across two FPGA regions](architecture.png)

Run the commands below from the repository root on Linux.

## Simulate without a board

To test the [bundled Verilog](../hardware/rtl/FlowSZCore.v), use GNU Make,
Bash, Verilator, a C++17 compiler and Python 3.10 or later. This simulation
runs without AMD tools or Chisel.

```bash
make sim
```

The [testbenches](sim/) exercise the read engine, write aligner, buffered
writer and complete kernel. The kernel test compares four frames per input
with the Python encoder. Each successful case prints `PASS`. The read and
write tests deliberately inject errors, so some passing cases show `error=1`.

If you changed the [Chisel core](../hardware/README.md#generate-verilog-and-run-tests),
regenerate the Verilog and run the same tests against it.

```bash
make rtl
FLOWSZ_RTL=hardware/generated/1core/FlowSZCore.v make sim
```

## Build a board image

Set up Vivado and Vitis with a U280 platform that matches the shell on
your board. The design targets `xilinx_u280_gen3x16_xdma_1_202211_1`.
To build an eight-core image targeting 275 MHz, replace the example path
with the path to your platform's `.xpfm` file.

```bash
export PLATFORM=/path/to/u280.xpfm
bash u280/scripts/build.sh 8
```

The [build script](scripts/build.sh) uses the bundled Verilog by default.
It writes `u280/build/8core_275mhz/flowsz_8core_275mhz.xclbin` and a
checksum file. Check the routed timing reports before running the image.
For a repeat build, supply the clock in MHz and a new output directory
after the core count. The output directory must not already exist.

| Cores | Default clock | HBM and placement settings |
| --- | --- | --- |
| 1 | 350 MHz | [1core.cfg](config/1core.cfg) |
| 2 | 325 MHz | [2core.cfg](config/2core.cfg) |
| 4 | 300 MHz | [4core.cfg](config/4core.cfg) |
| 8 | 275 MHz | [8core.cfg](config/8core.cfg) |

## Run and verify

On the machine with the U280, build both host programs with GNU Make, Bash,
a C++17 compiler and the Xilinx Runtime (XRT) development files. The build
uses `XILINX_XRT` or defaults to `/opt/xilinx/xrt`. Set `XRT_ROOT` to
override that location.

```bash
make host
```

Both programs expect an image containing the `FlowSZKernel` compute units
from the [board build](#build-a-board-image). If you built the image on
another machine, copy the `.xclbin` to the board host and set `image` to
its path. Set `--cores` and `--clock-mhz` to match the image. The clock
argument converts hardware cycles to seconds.

To check the [512-value sample](../hardware/src/test/resources/flowsz/sample.input.f32),
use an absolute error bound of 0.125 (binary32 bits `0x3e000000`).

```bash
image=u280/build/8core_275mhz/flowsz_8core_275mhz.xclbin
sample=hardware/src/test/resources/flowsz/sample.input.f32
u280/build/flowsz_host --xclbin "$image" --cores 8 --clock-mhz 275 \
  --input "$sample" --error-bound-bits 0x3e000000 --verify-all
```

Expect `PASS`, `verified_values=512` and `verification_violations=0`.
This sample fits in one frame. By default, [flowsz_host](host/flowsz_host.cpp)
splits larger inputs into frames of up to 30,720 values. It checks every
frame status. With `--verify-all`, it also decodes and verifies every input
frame on the first pass. Use `--dump-samples DIR` with a new directory to
save one input and payload pair per active core in each first-pass batch,
along with `samples.json`.

To exercise all eight cores, [flowsz_benchmark](host/flowsz_benchmark.cpp)
repeats the sample 64 times per core and checks each frame in the final
batch against the reference bytes.

```bash
image=u280/build/8core_275mhz/flowsz_8core_275mhz.xclbin
sample=hardware/src/test/resources/flowsz/sample.input.f32
u280/build/flowsz_benchmark --xclbin "$image" --cores 8 --clock-mhz 275 \
  --input "$sample" --values 512 --error-bound-bits 0x3e000000 \
  --expected hardware/src/test/resources/flowsz/sample.expected.fsz2
```

The benchmark should report `PASS` and `compressed_bytes_per_frame=384`.

## Benchmark scientific fields

The field benchmark requires Python 3.10 or later. Place the raw
[SDRBench](https://sdrbench.github.io/) fields in `exaalt/`,
`hurricane/` and `nyx/` under a common directory. Use the filenames in
[datasets.json](config/datasets.json). Replace `/path/to/datasets` with
that directory and choose a new output directory for each run.

```bash
image=u280/build/8core_275mhz/flowsz_8core_275mhz.xclbin
python3 u280/scripts/run_board.py --data-root /path/to/datasets \
  --xclbin "$image" --cores 8 --clock-mhz 275 --output u280/build/fields
```

The [runner](scripts/run_board.py) checks the size and checksum of all 25
fields. It multiplies each field's range by three relative error bounds
to obtain the absolute bounds. Each of the 75 runs produces a log of the
host output and a JSON file with the run parameters.

## Interpret throughput

Both programs report uncompressed input in decimal GB/s. For complete
fields, `flowsz_host` reports four timing scopes.

| Output field | Time included |
| --- | --- |
| `aggregate_kernel_input_GBps` | Longest hardware cycle count across cores per batch, summed over batches and divided by the supplied clock frequency |
| `resident_host_input_GBps` | Kernel launch through completion with input already in HBM |
| `transfer_inclusive_input_GBps` | Resident time plus input and output transfers |
| `overall_input_GBps` | Full processing loop, including batch preparation, transfers, verification and sample writes when enabled |

For repeated input, `flowsz_benchmark` reports kernel throughput for the
last launch and host throughput across all launches. Add
`--transfer-every-iteration` to include transfers in the host timing.
