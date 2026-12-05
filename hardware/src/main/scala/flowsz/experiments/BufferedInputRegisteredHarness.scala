package flowsz.experiments

import chisel3._
import chisel3.util.Cat
import flowsz.core.FlowSZParams

/** Closed OOC timing boundary for the matched replay control. */
class BufferedInputRegisteredHarness extends Module {
  private val p = FlowSZParams()
  val io = IO(new Bundle { val signature = Output(Bool()) })

  private val resetSync = RegInit("b11".U(2.W))
  resetSync := Cat(resetSync(0), false.B)
  dontTouch(resetSync)
  private val localReset = resetSync.orR

  private val sourceState = withReset(localReset) { RegInit(1.U(1024.W)) }
  private val feedback = sourceState(1023) ^ sourceState(1022) ^
    sourceState(1017) ^ sourceState(1012)
  sourceState := Cat(sourceState(1022, 0), feedback)
  dontTouch(sourceState)

  private val control = withReset(localReset) {
    Module(new BufferedInputControl(p))
  }
  dontTouch(control.io)

  control.io.cfg.valid := sourceState(0)
  control.io.cfg.bits.n := sourceState(32, 1)
  control.io.cfg.bits.ebBits := sourceState(64, 33)
  control.io.cfg.bits.version := sourceState(72, 65)
  control.io.cfg.bits.outputCapacityBytes := sourceState(136, 73)
  control.io.in.valid := sourceState(137)
  for (lane <- 0 until p.inputLanes) {
    val low = 138 + lane * 32
    control.io.in.bits.values(lane) := sourceState(low + 31, low)
  }
  private val keepLow = 138 + p.inputLanes * 32
  control.io.in.bits.keep := sourceState(keepLow + p.inputKeepBits - 1, keepLow)
  control.io.in.bits.last := sourceState(keepLow + p.inputKeepBits)
  control.io.write.ready := sourceState(keepLow + p.inputKeepBits + 1)
  control.io.result.ready := sourceState(keepLow + p.inputKeepBits + 2)
  control.io.abort := sourceState(keepLow + p.inputKeepBits + 3)

  private val captured = Cat(
    control.io.cfg.ready,
    control.io.in.ready,
    control.io.write.valid,
    control.io.write.bits.address,
    control.io.write.bits.data,
    control.io.write.bits.keep,
    control.io.result.valid,
    control.io.result.bits.asUInt,
    control.io.busy,
    localReset
  )
  private val sinkState = withReset(localReset) { RegInit(0.U(captured.getWidth.W)) }
  sinkState := captured
  dontTouch(sinkState)
  io.signature := sinkState.xorR
}
