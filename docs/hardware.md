# Hardware

Use Java 17, sbt 1.10.2, a C++17 compiler, GNU Make, and Verilator. The build pins
Scala 2.13.10, Chisel 3.5.6, and chiseltest 0.5.6. The core does not require
HardFloat or AMD tools for simulation.

From the repository root:

```bash
make hardware-test
make rtl
make sim
cd hardware
sbt 'runMain flowsz.emit.EmitRTL core generated/core'
sbt 'runMain flowsz.emit.EmitRTL 2 generated/2core'
sbt 'runMain flowsz.emit.EmitRTL 4 generated/4core'
sbt 'runMain flowsz.emit.EmitRTL 8 generated/8core'
```

`FlowSZCore` accepts up to sixteen binary32 values per cycle and produces
1024-bit addressed writes with byte enables. Its configuration includes value
count, binary32 absolute-bound bits, format version `2`, and output capacity.
Input, writes, and results use ready/valid handshakes. Preserve the input until
the result reports success; output writes before that point are speculative.
Each core-array member has independent configuration, input, output, and result
channels. The U280 build instead replicates the complete `FlowSZKernel`, including
memory transport.

`hardware/rtl/FlowSZRegisteredCore.v` contains the core and a closed timing harness.
The U280 wrapper instantiates the core module. `make rtl` generates a comparison
copy under `hardware/generated/registered/`; it does not overwrite the supplied
RTL. Set `FLOWSZ_RTL` to that file to use it in U280 simulation or packaging.

The test runner disables conflicting precompiled-header includes when combining
chiseltest with Verilator 5. It leaves the generated hardware unchanged.

The buffered-input experiment is in `flowsz.experiments`; it places three tile
banks before the same core. It is not part of the U280 production kernel.

See [validation](validation.md) for the checks performed on this source package.
