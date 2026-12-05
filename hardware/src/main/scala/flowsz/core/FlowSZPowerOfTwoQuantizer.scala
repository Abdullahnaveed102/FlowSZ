package flowsz.core

import chisel3._
import chisel3.util._

/** One tagged request for the strict FlowSZ power-of-two quantizer.
  *
  * `stepExponentOffset` is `s + 149`, where the reconstruction step is
  * exactly `2^s`.  The frame controller accepts only offsets 22 through 276
  * (`s` in -127 through 127).
  */
class FlowSZPowerOfTwoQuantizerRequest(val tagWidth: Int) extends Bundle {
  require(tagWidth > 0)

  val value = UInt(32.W)
  val stepExponentOffset = UInt(9.W)
  val tag = UInt(tagWidth.W)
}

/** One tagged result from the strict FlowSZ power-of-two quantizer. */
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

/**
  * Exact, elastic, initiation-interval-one implementation of the final FlowSZ
  * clean-nearest quantizer.
  *
  * For a finite binary32 input, write the exact value as
  * `sign * M * 2^e`.  If the decoder step is `2^s`, this module forms the
  * exact rational `M * 2^(e-s)` and rounds its magnitude to the nearest
  * integer, ties to even.  No floating-point multiplier, divider, reciprocal,
  * or add-one-half approximation exists in this datapath.
  *
  * The five registered boundaries are:
  *
  *   1. binary32 decode and exponent subtraction;
  *   2. low-order barrel-shift steps and shift classification;
  *   3. remaining shift steps plus quotient formation;
  *   4. ties-to-even increment and signed-int32 range check; and
  *   5. finite-reconstruction check and signed-result formation.
  *
  * A successful result is exactly representable as binary32 and reconstructs
  * to a finite binary32 value.  Its real-number error is therefore at most
  * half a step, which is the effective power-of-two bound and never exceeds
  * the requested bound carried in the stream header.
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

  // Stage one: decode x = (+/-) M * 2^e.  Expressing both exponents relative
  // to 2^-149 makes the shift a small signed subtraction:
  //   value offset = 0 for subnormals, E-1 for normals;
  //   step offset  = s+149, supplied once per frame by the controller.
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

  // Stage two: execute the low-order shift steps and exact guard/sticky
  // selection, then retain only one selected partial magnitude.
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

  // Stage three: finish the shift.  A legal nonzero normal significand cannot
  // fit int32 after a left shift above 8; a right shift above 24 always rounds
  // the 24-bit significand to zero.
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

  // Stage four: ties-to-even increment.
  private val roundUp = shiftReg.guard &&
    (shiftReg.sticky || shiftReg.magnitude(0))
  private val roundedMagnitude = Wire(UInt(33.W))
  roundedMagnitude := shiftReg.magnitude + roundUp

  // Complete the exact RNE and range check in the same registered stage.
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

  // Stage five: reconstruction-domain check and signed result.  For step
  // offset t=s+149,
  // a nonzero magnitude m reconstructs finitely iff
  //   floor(log2(m)) + t <= 276.
  // All int32 magnitudes are automatically safe for t<=245.  Above that, the
  // equivalent comparison is m < 2^(277-t), with exponent 1 through 31.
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
