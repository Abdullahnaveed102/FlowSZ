package flowsz.core

import chisel3._
import chisel3.util._

/**
  * Converts one selected 32-value residual block into one complete FSZ2
  * record.  Magnitude/sign formation is registered before the 31 independent
  * bit-plane transposes, so the block analyzer never sees the wide writer's
  * combinational fanout.
  */
class FlowSZRecordPacker(val p: FlowSZParams = FlowSZParams())
    extends Module {
  import FlowSZConstants._
  import FlowSZMath._

  val io = IO(new Bundle {
    val clear = Input(Bool())
    val in = Flipped(Decoupled(new FlowSZSelectedBlock))
    val out = Decoupled(new FlowSZWriteChunk(p))
    val busy = Output(Bool())
  })

  private val validReg = RegInit(false.B)
  private val addressReg = Reg(UInt(64.W))
  private val rateReg = Reg(UInt(5.W))
  private val magnitudesReg = Reg(Vec(BlockValues, UInt(31.W)))
  private val signsReg = Reg(UInt(32.W))

  private val canLoad = !validReg || io.out.ready

  io.in.ready := canLoad
  io.busy := validReg

  private val words = Wire(Vec(p.writerWords, UInt(32.W)))
  words.foreach(_ := 0.U)
  words(0) := byteSwap32(signsReg)
  for (plane <- 0 until 31) {
    val bytes = Wire(Vec(4, UInt(8.W)))
    for (group <- 0 until 4) {
      bytes(group) := Cat((0 until 8).map { within =>
        magnitudesReg(group * 8 + within)(plane)
      })
    }
    words(plane + 1) := Cat(bytes(3), bytes(2), bytes(1), bytes(0))
  }

  io.out.valid := validReg
  io.out.bits.address := addressReg
  io.out.bits.endAddress := addressReg + (recordWords(rateReg).pad(64) << 2)
  io.out.bits.data := words
  io.out.bits.keepWords := lowPrefixMask(recordWords(rateReg), p.writerWords)

  when(validReg) {
    assert(rateReg =/= 0.U, "FlowSZ packer cannot emit an empty record")
  }

  when(io.clear) {
    validReg := false.B
  }.elsewhen(canLoad) {
    validReg := io.in.valid
    when(io.in.valid) {
      addressReg := io.in.bits.address
      rateReg := io.in.bits.rate
      signsReg := Cat(io.in.bits.residuals.map(_(31)))
      for (index <- 0 until BlockValues) {
        magnitudesReg(index) :=
          magnitudeIgnoringIntMin(io.in.bits.residuals(index))(30, 0)
      }
    }
  }
}
