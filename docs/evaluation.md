# Evaluation

`evaluation/results/` contains recorded measurements, not new runs of this
repository. `scaling.tsv` and `clock_scaling.tsv` describe the repeated EXAALT
stream. `full_fields_1core.tsv` and `full_fields_8core.tsv` describe the complete
25-field corpus at three requested bounds. `quality.tsv` includes compression
quality and coding controls. The buffering tables report a matched core-only
experiment; their OOC timing target is distinct from board operating clocks.

## Plot the recorded results

```bash
python3 -m pip install -r evaluation/requirements.txt
make plots
```

This writes the combined quality/throughput figure and an input-hash manifest
to `evaluation/generated/plots/`.

## Acquire and validate datasets

Obtain the EXAALT Dataset 1, Hurricane Snapshot 48, and NYX Dataset 1 fields from
[SDRBench](https://sdrbench.github.io/). `evaluation/configs/datasets.json` records
the binary32 file identities, counts, shapes, and SHA-256 checksums. Arrange files
as `DATA_ROOT/exaalt/FIELD`, `DATA_ROOT/hurricane/FIELD`, and `DATA_ROOT/nyx/FIELD`
using the listed names. Do not change element order. The manifest retains the
checksums from the recorded campaign; the runner rehashes each supplied file.

```bash
python3 evaluation/scripts/run_board.py \
  --data-root /path/to/datasets --xclbin /path/to/flowsz_8core_275mhz.xclbin \
  --cores 8 --clock-mhz 275 --output evaluation/generated/full_fields_8core
```

The runner scans each field's range, converts relative bounds to binary32
absolute bounds, and invokes exhaustive first-pass verification. It records
commands, bounds, checksums, and host output. Frame/batch sweeps use the same
runner with `--values-per-frame` and `--frames-per-core`; use 4,096/16,384/30,720
values and batch depths 1/8/64 for the recorded sweep conditions.

Kernel throughput uses hardware counters; resident throughput includes launch
and wait time; PCIe-inclusive throughput also includes transfers and synchronization.
All rates use logical uncompressed bytes and decimal GB/s. Software-reference
encoding speed is not an FPGA performance measurement.

## Coding and buffering controls

```bash
python3 evaluation/scripts/coding_ablation.py field.f32 --bound 0.001
cd hardware
sbt 'runMain flowsz.emit.EmitRTL buffered generated/buffered'
```

The coding script holds quantization and frame size fixed while disabling
anchors or restricting each tile to one predictor. It is a scalar reference
and can take considerable time on complete fields. The hardware tests compare
the direct core and three-bank buffering control byte for byte. Their generated
cycle tables go under `evaluation/generated/`.

For core-only physical characterization, run Vivado with
`evaluation/scripts/implement_core.tcl`, supplying RTL, period in ns, a fresh
output directory, and top module. Use identical directives and timing boundaries
for direct and buffered cores. OOC results do not establish board frequency.

Recorded idle-subtracted energy divides active-minus-idle board power by the
kernel throughput measured in the power run. Host-system power is excluded.
