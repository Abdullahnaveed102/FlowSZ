# Streaming compression core

[FlowSZCore.v](rtl/FlowSZCore.v) contains the `FlowSZCore` module and all its
dependencies. You can use it directly in a Verilog design. To change the
core, edit the [Chisel source](src/main/scala/flowsz/core/FlowSZCore.scala)
and [regenerate the Verilog](#generate-verilog-and-run-tests).

## Connect one core

The [core interface](src/main/scala/flowsz/core/FlowSZTypes.scala) uses
ready/valid handshakes. A transfer occurs on a rising clock edge when both
signals are high. For example, `cfg.valid` corresponds to `io_cfg_valid` in
Verilog. Keep `abort` low during normal operation.

1. Send a [frame configuration](src/main/scala/flowsz/core/FrameInterface.scala)
   on `cfg`. Set `n` to the value count, `ebBits` to the binary32 bit pattern
   of the absolute error bound, `version` to the format identifier `2` and
   `outputCapacityBytes` to the available space in bytes. To cover the
   largest possible records, allow 24 bytes for the frame header and
   1,036 bytes per 256-value tile, including a partial final tile.
2. Supply 16 values per beat on `in`. Only the final beat may be partial.
   Fill lanes from lane zero, set the corresponding low bits of `keep`
   and assert `last` on the final beat. For example, a 19-value frame uses
   masks `0xffff` and `0x0007`.
3. Accept `write` transfers throughout the frame, including after the last
   input beat. Each transfer carries a byte offset from the start of the frame,
   1,024 data bits and 128 byte enables. The core writes each tile header to
   a reserved address once it has analyzed all eight blocks.
4. Monitor `result` even while sending input. An error can end the frame
   early. On success, the first `compressedBytes` bytes form a
   [FlowSZ frame](../software/FORMAT.md). On failure, check `error`, discard
   the writes and retain the input. Once you accept the result, the core
   can accept the next configuration without a reset.

## Block packing and tile assembly

For the residuals `[5, -2, 3, -4]` followed by 28 zeros, the largest
magnitude is 5 (binary `101`). The
[packer](src/main/scala/flowsz/core/FlowSZRecordPacker.scala) therefore emits
one sign word and three magnitude planes, totaling 16 bytes.

![Sign and magnitude packing and the tile layout with space reserved for eight descriptors and an optional anchor](assembly.png)

## Generate Verilog and run tests

Run these commands from the repository root on Linux with GNU Make, sbt
and a JDK. JDK 17 works for both generation and testing. The tests also
use Bash, Verilator and a C++ compiler. On its first run, sbt downloads
any missing [Scala dependencies](build.sbt).

```bash
make rtl             # Generate the single-core Verilog
make rtl CORES=4     # Generate an array of four independent cores
make hardware-test   # Run the Chisel tests for the core and arrays
```

The first two commands write `hardware/generated/1core/FlowSZCore.v` and
`hardware/generated/4core/FlowSZCoreArray4.v`. They leave the bundled
Verilog unchanged. For 2, 4 or 8 cores, the
[array](src/main/scala/flowsz/core/multicore/FlowSZCoreArray.scala) provides
separate input, output and control ports for each core.

The [tests](src/test/scala/flowsz/) check encoded bytes, error bounds,
backpressure, recovery and isolation between cores. A successful run ends
with `All tests passed.` The Python and Chisel tests use the same
[quantizer cases](src/test/resources/flowsz/quantizer.json).

The [U280 build](../u280/README.md) uses the bundled single-core Verilog by
default. Vitis replicates the entire kernel, including its memory interfaces.
