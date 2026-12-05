# Validation

Checked locally on 4 December 2026:

- Six software test methods, including 221 directed quantizer cases,
  malformed streams, partial tiles, and independent C++ verification.
- Thirteen Chisel tests covering the core, quantizer, multicore isolation,
  buffered-input control, and failure recovery.
- U280 reader, write-aligner, buffered-writer, and complete-kernel simulation.
  The kernel test checks four frames per case against reference bytes.
- RTL generation for the single core and 2/4/8-core arrays. The single-core
  generated RTL matches the supplied RTL after removing comments/whitespace.
- Both XRT host applications compile and their command-line help runs.
- Vivado 2023.2 IP integrity checks and `.xo` kernel packaging pass.
- The reference encoder matches the existing model byte for byte on 120
  deterministic cases; both coding ablations also match.
- A separate copy containing only release files passes the software tests,
  package installation, and command-line compression/decompression.
- The combined results figure regenerates from the included tables.

No new full place-and-route run or physical-board experiment was performed for
this repository extraction. Recorded throughput and energy tables describe the
original board campaign. GitHub Actions is configured but has not run remotely.
