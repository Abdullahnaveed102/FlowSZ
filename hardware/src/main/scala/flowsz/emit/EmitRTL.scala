package flowsz.emit

import chisel3.stage.ChiselStage
import flowsz.core.FlowSZCore
import flowsz.core.multicore.FlowSZCoreArray

/** Export the streaming core or an array of independent cores. */
object EmitRTL extends App {
  require(args.length == 2, "usage: EmitRTL <1|2|4|8> <output-directory>")
  val stage = new ChiselStage
  val options = Array("--target-dir", args(1))
  args(0) match {
    case "1" | "core" => stage.emitVerilog(new FlowSZCore, options)
    case "2" | "4" | "8" => stage.emitVerilog(new FlowSZCoreArray(args(0).toInt), options)
    case other => throw new IllegalArgumentException(s"unsupported core count: $other")
  }
}
