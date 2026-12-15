package flowsz.core

import chisel3._
import chisel3.util._

/** The step is 2^s. The controller encodes s as s + 149 so the supported
  * exponents from -127 through 127 fit in an unsigned nine-bit field.
  */
class FlowSZPowerOfTwoQuantizerRequest(val tagWidth: Int) extends Bundle {
  require(tagWidth > 0)

  val value = UInt(32.W)
  val stepExponentOffset = UInt(9.W)
  val tag = UInt(tagWidth.W)
}

/** The response carries the input tag even when quantization fails. */
class FlowSZPowerOfTwoQuantizerResponse(val tagWidth: Int) extends Bundle {
  require(tagWidth > 0)

  val q = SInt(32.W)
  val invalid = Bool()
  val tag = UInt(tagWidth.W)
}

private[core] class FlowSZQuantizerDecodeStage(
    val tagWidth: Int
) extends Bundle {
  val sign = Bool()
  val significand = UInt(24.W)
  val shift = SInt(10.W)
  val stepExponentOffset = UInt(9.W)
  val invalid = Bool()
  val tag = UInt(tagWidth.W)
}

private[core] class FlowSZQuantizerShiftLowStage(
    val tagWidth: Int
) extends Bundle {
  val sign = Bool()
  val partialMagnitude = UInt(33.W)
  val remainingAmount = UInt(5.W)
  val shiftLeft = Bool()
  val leftTooFar = Bool()
  val rightTooFar = Bool()
  val significandNonzero = Bool()
  val guard = Bool()
  val sticky = Bool()
  val stepExponentOffset = UInt(9.W)
  val invalid = Bool()
  val tag = UInt(tagWidth.W)
}

private[core] class FlowSZQuantizerShiftStage(
    val tagWidth: Int
) extends Bundle {
  val sign = Bool()
  val magnitude = UInt(33.W)
  val guard = Bool()
  val sticky = Bool()
  val stepExponentOffset = UInt(9.W)
  val invalid = Bool()
  val tag = UInt(tagWidth.W)
}

private[core] class FlowSZQuantizerRoundStage(
    val tagWidth: Int
) extends Bundle {
  val sign = Bool()
  val magnitude = UInt(33.W)
  val stepExponentOffset = UInt(9.W)
  val invalid = Bool()
  val tag = UInt(tagWidth.W)
}

/** A five-stage lane accepts one binary32 value per cycle. For a significand
  * M, exponent e and step 2^s, it rounds M * 2^(e-s) to the nearest integer,
  * breaking ties toward the even integer. Scaling by a power of two preserves
  * the significand. For accepted inputs the reconstruction is exact and
  * the absolute error is at most half a step.
  */
class FlowSZPowerOfTwoQuantizerPipeline(val tagWidth: Int) extends Module {
  require(tagWidth > 0)

  val io = IO(new Bundle {
    val in = Flipped(
      Decoupled(new FlowSZPowerOfTwoQuantizerRequest(tagWidth))
    )
    val out = Decoupled(
      new FlowSZPowerOfTwoQuantizerResponse(tagWidth)
    )
  })

  private val decodeValid = RegInit(false.B)
  private val shiftLowValid = RegInit(false.B)
  private val shiftValid = RegInit(false.B)
  private val roundValid = RegInit(false.B)
  private val resultValid = RegInit(false.B)
  private val decodeReg = Reg(new FlowSZQuantizerDecodeStage(tagWidth))
  private val shiftLowReg = Reg(new FlowSZQuantizerShiftLowStage(tagWidth))
  private val shiftReg = Reg(new FlowSZQuantizerShiftStage(tagWidth))
  private val roundReg = Reg(new FlowSZQuantizerRoundStage(tagWidth))
  private val resultReg = Reg(
    new FlowSZPowerOfTwoQuantizerResponse(tagWidth)
  )

  private val resultReady = !resultValid || io.out.ready
  private val roundReady = !roundValid || resultReady
  private val shiftReady = !shiftValid || roundReady
  private val shiftLowReady = !shiftLowValid || shiftReady
  private val decodeReady = !decodeValid || shiftLowReady

  io.in.ready := decodeReady
  io.out.valid := resultValid
  io.out.bits := resultReg

  // Stage 1. Decode the significand and align both exponents to 2^-149.
  // Subnormal values have offset zero. Normal values use the biased
  // exponent minus one.
  private val inputExponent = io.in.bits.value(30, 23)
  private val inputFraction = io.in.bits.value(22, 0)
  private val inputSubnormal = inputExponent === 0.U
  private val inputSignificand = Mux(
    inputSubnormal,
    Cat(0.U(1.W), inputFraction),
    Cat(1.U(1.W), inputFraction)
  )
  private val inputValueExponentOffset = Wire(UInt(9.W))
  inputValueExponentOffset := Mux(
    inputSubnormal,
    0.U,
    inputExponent - 1.U
  )
  private val inputShift = Wire(SInt(10.W))
  inputShift := inputValueExponentOffset.zext -
    io.in.bits.stepExponentOffset.zext
  private val inputStepInvalid =
    io.in.bits.stepExponentOffset < 22.U ||
      io.in.bits.stepExponentOffset > 276.U
  private val inputInvalid = inputExponent.andR || inputStepInvalid

  when(decodeReady) {
    decodeValid := io.in.valid
    when(io.in.valid) {
      decodeReg.sign := io.in.bits.value(31)
      decodeReg.significand := inputSignificand
      decodeReg.shift := inputShift
      decodeReg.stepExponentOffset := io.in.bits.stepExponentOffset
      decodeReg.invalid := inputInvalid
      decodeReg.tag := io.in.bits.tag
    }
  }

  // Stage 2. Begin the shift and compute guard and sticky bits for rounding.
  private val shiftLeft = decodeReg.shift >= 0.S
  private val leftAmountWide = decodeReg.shift.asUInt
  private val leftTooFar = leftAmountWide > 8.U
  private val leftAmount = leftAmountWide(3, 0)
  private val leftInput = Cat(0.U(9.W), decodeReg.significand)

  private val rightAmountWide = (-decodeReg.shift).asUInt
  private val rightTooFar = rightAmountWide > 24.U
  private val rightAmount = Wire(UInt(5.W))
  rightAmount := Mux(
    shiftLeft || rightTooFar,
    1.U,
    rightAmountWide(4, 0)
  )
  private val leftLowAmount = leftAmount(1, 0)
  private val rightLowAmount = rightAmount(1, 0)
  private val leftPartial =
    (leftInput << leftLowAmount)(32, 0)
  private val rightPartial =
    (decodeReg.significand >> rightLowAmount)(23, 0)
  private val partialMagnitude = Mux(
    shiftLeft,
    leftPartial,
    rightPartial.pad(33)
  )
  private val leftRemainingAmount =
    Cat(0.U(1.W), leftAmount(3, 2), 0.U(2.W))
  private val rightRemainingAmount =
    Cat(rightAmount(4, 2), 0.U(2.W))
  private val remainingAmount = Mux(
    shiftLeft,
    leftRemainingAmount,
    rightRemainingAmount
  )
  private val rightGuard = MuxLookup(
    rightAmount,
    false.B,
    (1 to 24).map(amount => amount.U -> decodeReg.significand(amount - 1))
  )
  private val rightSticky = MuxLookup(
    rightAmount,
    false.B,
    (1 to 24).map { amount =>
      amount.U -> (if (amount == 1) false.B
                   else decodeReg.significand(amount - 2, 0).orR)
    }
  )

  when(shiftLowReady) {
    shiftLowValid := decodeValid
    when(decodeValid) {
      shiftLowReg.sign := decodeReg.sign
      shiftLowReg.partialMagnitude := partialMagnitude
      shiftLowReg.remainingAmount := remainingAmount
      shiftLowReg.significandNonzero := decodeReg.significand.orR
      shiftLowReg.guard := !shiftLeft && !rightTooFar && rightGuard
      shiftLowReg.sticky := !shiftLeft && !rightTooFar && rightSticky
      shiftLowReg.shiftLeft := shiftLeft
      shiftLowReg.leftTooFar := leftTooFar
      shiftLowReg.rightTooFar := rightTooFar
      shiftLowReg.stepExponentOffset := decodeReg.stepExponentOffset
      shiftLowReg.invalid := decodeReg.invalid
      shiftLowReg.tag := decodeReg.tag
    }
  }

  // Stage 3. A normal significand overflows int32 if shifted left by more
  // than eight bits. A right shift of more than 24 bits rounds to zero.
  private val leftMagnitude =
    (shiftLowReg.partialMagnitude << shiftLowReg.remainingAmount)(32, 0)
  private val rightQuotient =
    (shiftLowReg.partialMagnitude >> shiftLowReg.remainingAmount)(32, 0)

  when(shiftReady) {
    shiftValid := shiftLowValid
    when(shiftLowValid) {
      shiftReg.sign := shiftLowReg.sign
      shiftReg.magnitude := Mux(
        shiftLowReg.shiftLeft,
        leftMagnitude,
        Mux(
          shiftLowReg.rightTooFar,
          0.U,
          rightQuotient.pad(33)
        )
      )
      shiftReg.guard := shiftLowReg.guard
      shiftReg.sticky := shiftLowReg.sticky
      shiftReg.stepExponentOffset := shiftLowReg.stepExponentOffset
      shiftReg.invalid := shiftLowReg.invalid ||
        (shiftLowReg.shiftLeft && shiftLowReg.leftTooFar &&
          shiftLowReg.significandNonzero)
      shiftReg.tag := shiftLowReg.tag
    }
  }

  // Stage 4. For an exact tie, increment only an odd quotient.
  private val roundUp = shiftReg.guard &&
    (shiftReg.sticky || shiftReg.magnitude(0))
  private val roundedMagnitude = Wire(UInt(33.W))
  roundedMagnitude := shiftReg.magnitude + roundUp

  private val positiveOverflow = !shiftReg.sign &&
    roundedMagnitude > "h7fffffff".U
  private val negativeOverflow = shiftReg.sign &&
    roundedMagnitude > "h80000000".U

  when(roundReady) {
    roundValid := shiftValid
    when(shiftValid) {
      roundReg.sign := shiftReg.sign
      roundReg.magnitude := roundedMagnitude
      roundReg.stepExponentOffset := shiftReg.stepExponentOffset
      roundReg.invalid := shiftReg.invalid || positiveOverflow ||
        negativeOverflow
      roundReg.tag := shiftReg.tag
    }
  }

  // Stage 5. For a nonzero magnitude m and step offset t, reconstruction
  // is finite when floor(log2(m)) + t <= 276. All int32 magnitudes satisfy
  // this for t <= 245. For larger offsets, compare m with 2^(277-t).
  private val reconstructionLimitExponent = Wire(UInt(5.W))
  reconstructionLimitExponent :=
    (277.U(10.W) - roundReg.stepExponentOffset)(4, 0)
  private val reconstructionLimit = Wire(UInt(33.W))
  reconstructionLimit :=
    (1.U(33.W) << reconstructionLimitExponent)(32, 0)
  private val reconstructionOverflow = roundReg.magnitude.orR &&
    roundReg.stepExponentOffset > 245.U &&
    roundReg.magnitude >= reconstructionLimit

  private val negativeBits =
    (~roundReg.magnitude(31, 0)).asUInt + 1.U
  private val signedBits = Mux(
    roundReg.sign && roundReg.magnitude.orR,
    negativeBits,
    roundReg.magnitude(31, 0)
  )
  private val finalInvalid = roundReg.invalid || reconstructionOverflow

  when(resultReady) {
    resultValid := roundValid
    when(roundValid) {
      resultReg.q := signedBits.asSInt
      resultReg.invalid := finalInvalid
      resultReg.tag := roundReg.tag
    }
  }
}
