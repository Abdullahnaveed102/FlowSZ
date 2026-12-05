package flowsz.core

import chisel3._
import chisel3.util.Cat

/**
  * Closed timing boundary for the 16-input-lane, 1024-bit FlowSZ single core.
  * The lanes are datapath width within one compressor, not replicated cores.
  */
class FlowSZRegisteredCore extends Module {
  private val p = FlowSZParams()

  val io = IO(new Bundle {
    val signature = Output(Bool())
  })

  private val resetSync = RegInit("b11".U(2.W))
  resetSync := Cat(resetSync(0), false.B)
  dontTouch(resetSync)
  private val localReset = resetSync.orR

  private val sourceState = withReset(localReset) {
    RegInit(1.U(1024.W))
  }
  private val feedback = sourceState(1023) ^ sourceState(1022) ^
    sourceState(1017) ^ sourceState(1012)
  sourceState := Cat(sourceState(1022, 0), feedback)
  dontTouch(sourceState)

  private val core = withReset(localReset) { Module(new FlowSZCore(p)) }
  dontTouch(core.io)

  core.io.cfg.valid := sourceState(0)
  core.io.cfg.bits.n := sourceState(32, 1)
  core.io.cfg.bits.ebBits := sourceState(64, 33)
  core.io.cfg.bits.version := sourceState(72, 65)
  core.io.cfg.bits.outputCapacityBytes := sourceState(136, 73)
  core.io.in.valid := sourceState(137)
  for (lane <- 0 until p.inputLanes) {
    val low = 138 + lane * 32
    core.io.in.bits.values(lane) := sourceState(low + 31, low)
  }
  private val keepLow = 138 + p.inputLanes * 32
  core.io.in.bits.keep :=
    sourceState(keepLow + p.inputKeepBits - 1, keepLow)
  core.io.in.bits.last := sourceState(keepLow + p.inputKeepBits)
  core.io.write.ready := sourceState(keepLow + p.inputKeepBits + 1)
  core.io.result.ready := sourceState(keepLow + p.inputKeepBits + 2)
  core.io.abort := sourceState(keepLow + p.inputKeepBits + 3)

  private val capturedCoreOutputs = Cat(
    core.io.cfg.ready,
    core.io.in.ready,
    core.io.write.valid,
    core.io.write.bits.address,
    core.io.write.bits.data,
    core.io.write.bits.keep,
    core.io.result.valid,
    core.io.result.bits.success,
    core.io.result.bits.error,
    core.io.result.bits.compressedBytes,
    core.io.result.bits.totalCycles,
    core.io.result.bits.firstInputToDoneCycles,
    core.io.result.bits.inputCycles,
    core.io.result.bits.sourceStallCycles,
    core.io.result.bits.inputBackpressureCycles,
    core.io.result.bits.paddingCycles,
    core.io.result.bits.finalizerBusyCycles,
    core.io.result.bits.replayBusyCycles,
    core.io.result.bits.packerBusyCycles,
    core.io.result.bits.outputCycles,
    core.io.result.bits.outputStallCycles,
    core.io.result.bits.tileBankStallCycles,
    core.io.result.bits.groupBankStallCycles,
    core.io.result.bits.acceptedValues,
    core.io.result.bits.launchedTiles,
    core.io.result.bits.emittedBeats,
    core.io.result.bits.emittedBytes,
    core.io.busy,
    localReset
  )
  private val sinkState = withReset(localReset) {
    RegInit(0.U(capturedCoreOutputs.getWidth.W))
  }
  sinkState := capturedCoreOutputs
  dontTouch(sinkState)

  io.signature := sinkState.xorR
}
