package flowsz.emit

import chisel3.stage.ChiselStage
import flowsz.core.{FlowSZCore, FlowSZRegisteredCore}
import flowsz.core.multicore.FlowSZCoreArray
import flowsz.experiments.BufferedInputRegisteredHarness

/** Generate a stream-facing core, registered core, or independent core array. */
object EmitRTL extends App {
  require(args.length == 2, "usage: EmitRTL <core|registered|2|4|8|buffered> <output-directory>")
  val stage = new ChiselStage
  val options = Array("--target-dir", args(1))
  args(0) match {
    case "core" => stage.emitVerilog(new FlowSZCore, options)
    case "registered" => stage.emitVerilog(new FlowSZRegisteredCore, options)
    case "buffered" => stage.emitVerilog(new BufferedInputRegisteredHarness, options)
    case "2" | "4" | "8" => stage.emitVerilog(new FlowSZCoreArray(args(0).toInt), options)
    case other => throw new IllegalArgumentException(s"unsupported RTL target: $other")
  }
}
