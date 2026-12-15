package flowsz.core

import chisel3._
import chisel3.util._

private[core] object FlowSZWriterState extends ChiselEnum {
  val idle, globalHeader, stream, done, failed = Value
}

/** Write the frame header, then accept records and tile headers at byte
  * offsets relative to the start of the frame. The analyzer reserves space
  * for each tile header and supplies its contents after the last block.
  */
class FlowSZAddressWriter(val p: FlowSZParams = FlowSZParams())
    extends Module {
  import FlowSZConstants._

  private val State = FlowSZWriterState
  private val state = RegInit(State.idle)
  private val startReg = Reg(new FlowSZFrameStart)
  private val doneBytes = RegInit(0.U(64.W))
  // Register the capacity check separately from the queue read. The pending
  // register can drain and refill in the same cycle.
  private val pendingChunk = Reg(new FlowSZWriteChunk(p))
  private val pendingValid = RegInit(false.B)
  private val pendingFits = RegInit(false.B)

  val io = IO(new Bundle {
    val clear = Input(Bool())
    val halt = Input(Bool())
    val start = Flipped(Decoupled(new FlowSZFrameStart))
    val chunk = Flipped(Decoupled(new FlowSZWriteChunk(p)))
    val finish = Flipped(Valid(UInt(64.W)))
    val write = Decoupled(new FlowSZMemoryWrite(p))
    val done = Valid(UInt(64.W))
    val error = Valid(UInt(ErrorCode.Width.W))
    val busy = Output(Bool())
  })

  private def byteKeep(wordKeep: UInt): UInt =
    VecInit((0 until p.writerBytes).map(byte => wordKeep(byte / 4))).asUInt

  private val globalWords = Wire(Vec(p.writerWords, UInt(32.W)))
  globalWords.foreach(_ := 0.U)
  globalWords(0) := MagicWord.U
  globalWords(1) := DescriptorWord.U
  globalWords(2) := startReg.n
  globalWords(3) := startReg.ebBits
  globalWords(4) := startReg.numTiles
  globalWords(5) := FrameFeatureFlags.U
  private val globalWordKeep =
    ((BigInt(1) << GlobalHeaderWords) - 1).U(p.writerWords.W)

  private val headerFits =
    GlobalHeaderBytes.U(64.W) <= startReg.outputCapacityBytes

  io.start.ready := state === State.idle
  private val pendingFire = state === State.stream && pendingValid &&
    pendingFits && io.write.ready && !io.halt
  io.chunk.ready := state === State.stream && !io.halt &&
    (!pendingValid || pendingFire)
  io.write.valid :=
    (state === State.globalHeader && headerFits) ||
      (state === State.stream && pendingValid && pendingFits && !io.halt)
  io.write.bits.address := Mux(
    state === State.globalHeader,
    0.U,
    pendingChunk.address
  )
  io.write.bits.data := Mux(
    state === State.globalHeader,
    Cat(globalWords.reverse),
    Cat(pendingChunk.data.reverse)
  )
  io.write.bits.keep := Mux(
    state === State.globalHeader,
    byteKeep(globalWordKeep),
    byteKeep(pendingChunk.keepWords)
  )

  io.done.valid := state === State.done
  io.done.bits := doneBytes
  io.error.valid := state === State.failed
  io.error.bits := ErrorCode.InsufficientCapacity.U
  io.busy := state =/= State.idle

  when(state === State.stream && pendingValid) {
    assert(pendingChunk.keepWords.orR, "FlowSZ writer chunk cannot be empty")
    assert(
      (pendingChunk.keepWords & (pendingChunk.keepWords + 1.U)) === 0.U,
      "FlowSZ write mask must enable consecutive words from word zero"
    )
  }

  when(io.chunk.fire) {
    pendingChunk := io.chunk.bits
    pendingFits := io.chunk.bits.endAddress <= startReg.outputCapacityBytes
    pendingValid := true.B
  }.elsewhen(pendingFire) {
    pendingValid := false.B
  }

  when(io.clear) {
    state := State.idle
    doneBytes := 0.U
    pendingValid := false.B
    pendingFits := false.B
  }.otherwise {
    switch(state) {
      is(State.idle) {
        when(io.start.fire) {
          startReg := io.start.bits
          doneBytes := 0.U
          pendingValid := false.B
          pendingFits := false.B
          state := State.globalHeader
        }
      }
      is(State.globalHeader) {
        when(!headerFits) {
          state := State.failed
        }.elsewhen(io.write.fire) {
          state := State.stream
        }
      }
      is(State.stream) {
        when(pendingValid && !pendingFits) {
          state := State.failed
        }.elsewhen(io.finish.valid && !pendingValid) {
          doneBytes := io.finish.bits
          state := State.done
        }
      }
      is(State.done) {}
      is(State.failed) {}
    }
  }
}
