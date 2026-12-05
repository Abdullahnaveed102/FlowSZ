package flowsz.core

import chisel3._
import chisel3.util.{Cat, PriorityEncoder, Reverse}

private[core] object FlowSZMath {
  def isIntMin(value: UInt): Bool = value === "h80000000".U

  def magnitudeIgnoringIntMin(value: UInt): UInt =
    Mux(
      isIntMin(value),
      0.U(32.W),
      Mux(value(31), (~value + 1.U)(31, 0), value)
    )

  def maxU(a: UInt, b: UInt): UInt = Mux(a > b, a, b)

  def maxTree(values: Seq[UInt]): UInt = {
    require(values.nonEmpty)
    if (values.length == 1) values.head
    else
      maxTree(values.grouped(2).map {
        case Seq(a, b) => maxU(a, b)
        case Seq(a) => a
      }.toSeq)
  }

  def orTree(values: Seq[UInt]): UInt = {
    require(values.nonEmpty)
    if (values.length == 1) values.head
    else
      orTree(values.grouped(2).map {
        case Seq(a, b) => a | b
        case Seq(a) => a
      }.toSeq)
  }

  def rateFromMagnitude(magnitude: UInt): UInt = {
    val rate = WireDefault(0.U(5.W))
    when(magnitude(30, 0).orR) {
      rate := 31.U - PriorityEncoder(Reverse(magnitude(30, 0)))
    }
    rate
  }

  def recordWords(rate: UInt): UInt =
    Mux(rate === 0.U, 0.U(6.W), rate.pad(6) + 1.U)

  def byteSwap32(value: UInt): UInt =
    Cat(value(7, 0), value(15, 8), value(23, 16), value(31, 24))

  def lowPrefixMask(count: UInt, width: Int): UInt = {
    require(width > 0)
    val wide = ((1.U((width + 1).W) << count) - 1.U)(width - 1, 0)
    Mux(count === 0.U, 0.U(width.W), wide)
  }
}
