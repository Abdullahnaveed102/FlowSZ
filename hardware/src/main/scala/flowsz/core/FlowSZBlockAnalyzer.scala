package flowsz.core

import chisel3._
import chisel3.util._
import flowsz.core.ErrorCode

private[core] class FlowSZResidualBeat(val p: FlowSZParams)
    extends Bundle {
  val row = UInt(p.rowBits.W)
  val tile = UInt(25.W)
  val lastFrameTile = Bool()
  val q0 = UInt(32.W)
  val q1 = UInt(32.W)
  val lz1 = Vec(p.inputLanes, UInt(32.W))
  val lz2 = Vec(p.inputLanes, UInt(32.W))
}

private[core] class FlowSZLaneRateBeat(val p: FlowSZParams)
    extends Bundle {
  private val groups = p.inputLanes / 4
  val row = UInt(p.rowBits.W)
  val tile = UInt(25.W)
  val lastFrameTile = Bool()
  val q0 = UInt(32.W)
  val q1 = UInt(32.W)
  val lz1 = Vec(p.inputLanes, UInt(32.W))
  val lz2 = Vec(p.inputLanes, UInt(32.W))
  val lz1GroupMagnitudes = Vec(groups, UInt(32.W))
  val lz2GroupMagnitudes = Vec(groups, UInt(32.W))
  val lz1TailGroupMagnitudes = Vec(groups, UInt(32.W))
  val lz2TailGroupMagnitudes = Vec(groups, UInt(32.W))
  val lz1GroupIntMin = UInt(groups.W)
  val lz2GroupIntMin = UInt(groups.W)
  val lz1TailGroupIntMin = UInt(groups.W)
  val lz2TailGroupIntMin = UInt(groups.W)
}

/** Four-lane partial reductions keep the 16-way maximum off one cycle. */
private[core] class FlowSZGroupRateBeat(val p: FlowSZParams)
    extends Bundle {
  val row = UInt(p.rowBits.W)
  val tile = UInt(25.W)
  val lastFrameTile = Bool()
  val q0 = UInt(32.W)
  val q1 = UInt(32.W)
  val lz1 = Vec(p.inputLanes, UInt(32.W))
  val lz2 = Vec(p.inputLanes, UInt(32.W))
  val lz1Magnitude = UInt(32.W)
  val lz2Magnitude = UInt(32.W)
  val lz1TailMagnitude = UInt(32.W)
  val lz2TailMagnitude = UInt(32.W)
  val lz1IntMin = Bool()
  val lz2IntMin = Bool()
  val lz1TailIntMin = Bool()
  val lz2TailIntMin = Bool()
}

private[core] class FlowSZRateBeat(val p: FlowSZParams)
    extends Bundle {
  val row = UInt(p.rowBits.W)
  val tile = UInt(25.W)
  val lastFrameTile = Bool()
  val q0 = UInt(32.W)
  val q1 = UInt(32.W)
  val lz1 = Vec(p.inputLanes, UInt(32.W))
  val lz2 = Vec(p.inputLanes, UInt(32.W))
  val lz1Rate = UInt(5.W)
  val lz2Rate = UInt(5.W)
  val lz1IntMin = Bool()
  val lz2IntMin = Bool()
  val lz1TailRate = UInt(5.W)
  val lz2TailRate = UInt(5.W)
  val lz1TailIntMin = Bool()
  val lz2TailIntMin = Bool()
}

private[core] class FlowSZBlockSummary extends Bundle {
  val block = UInt(3.W)
  val tile = UInt(25.W)
  val lastFrameTile = Bool()
  val q0 = UInt(32.W)
  val q1 = UInt(32.W)
  val lz1 = Vec(FlowSZConstants.BlockValues, UInt(32.W))
  val lz2 = Vec(FlowSZConstants.BlockValues, UInt(32.W))
  val lz1Rate = UInt(5.W)
  val lz2Rate = UInt(5.W)
  val lz1IntMin = Bool()
  val lz2IntMin = Bool()
  val lz1TailRate = UInt(5.W)
  val lz2TailRate = UInt(5.W)
  val lz1TailIntMin = Bool()
  val lz2TailIntMin = Bool()
}

private[core] class FlowSZModeCandidate extends Bundle {
  val useLz2 = Bool()
  val rate = UInt(5.W)
  val words = UInt(6.W)
  val invalid = Bool()
}

private[core] class FlowSZAnchorDeltas extends Bundle {
  val q0 = UInt(32.W)
  val balancedAnchorValue = UInt(32.W)
  val delta = UInt(32.W)
  val halfDelta = UInt(32.W)
  val otherHalf = UInt(32.W)
}

private[core] class FlowSZAnchorMetrics extends Bundle {
  val block = UInt(3.W)
  val tile = UInt(25.W)
  val lastFrameTile = Bool()
  val lz1 = Vec(FlowSZConstants.BlockValues, UInt(32.W))
  val lz2 = Vec(FlowSZConstants.BlockValues, UInt(32.W))
  val lz1Rate = UInt(5.W)
  val lz2Rate = UInt(5.W)
  val lz1IntMin = Bool()
  val lz2IntMin = Bool()
  val lz1TailRate = UInt(5.W)
  val lz2TailRate = UInt(5.W)
  val lz1TailIntMin = Bool()
  val lz2TailIntMin = Bool()
  val q0 = UInt(32.W)
  val balancedAnchorValue = UInt(32.W)
  val delta = UInt(32.W)
  val halfDelta = UInt(32.W)
  val otherHalf = UInt(32.W)
  val deltaRate = UInt(5.W)
  val halfRate = UInt(5.W)
  val otherHalfRate = UInt(5.W)
}

private[core] class FlowSZBlockCandidates extends Bundle {
  val block = UInt(3.W)
  val tile = UInt(25.W)
  val lastFrameTile = Bool()
  val lz1 = Vec(FlowSZConstants.BlockValues, UInt(32.W))
  val lz2 = Vec(FlowSZConstants.BlockValues, UInt(32.W))
  val plain = new FlowSZModeCandidate
  val q0Anchor = new FlowSZModeCandidate
  val balancedAnchor = new FlowSZModeCandidate
  val q0 = UInt(32.W)
  val balancedAnchorValue = UInt(32.W)
  val delta = UInt(32.W)
  val halfDelta = UInt(32.W)
  val otherHalf = UInt(32.W)
}

private[core] class FlowSZAnchorChoice extends Bundle {
  val block = UInt(3.W)
  val tile = UInt(25.W)
  val lastFrameTile = Bool()
  val lz1 = Vec(FlowSZConstants.BlockValues, UInt(32.W))
  val lz2 = Vec(FlowSZConstants.BlockValues, UInt(32.W))
  val plain = new FlowSZModeCandidate
  val anchor = new FlowSZModeCandidate
  val balanced = Bool()
  val anchorValue = UInt(32.W)
  val delta = UInt(32.W)
  val halfDelta = UInt(32.W)
  val otherHalf = UInt(32.W)
}

private[core] class FlowSZBlockDecision extends Bundle {
  val block = UInt(3.W)
  val tile = UInt(25.W)
  val lastFrameTile = Bool()
  val lz1 = Vec(FlowSZConstants.BlockValues, UInt(32.W))
  val lz2 = Vec(FlowSZConstants.BlockValues, UInt(32.W))
  val useLz2 = Bool()
  val rate = UInt(5.W)
  val invalid = Bool()
  val anchored = Bool()
  val anchor = UInt(32.W)
  val anchoredResidual0 = UInt(32.W)
  val anchoredResidual1 = UInt(32.W)
}

/**
  * One-pass FSZ2 analyzer.
  *
  * The core quantizes and predicts every value once.  A block is retained only
  * until its final input row reaches the rate stage.  The selected residuals
  * then leave through `block`; the eight-byte tile header is backpatched through
  * `tileHeader` when block seven completes.  No full quantized tile or replay
  * arithmetic exists in this module.
  */
class FlowSZBlockAnalyzer(val p: FlowSZParams = FlowSZParams())
    extends Module {
  import FlowSZConstants._
  import FlowSZMath._

  private val tagWidth = 1 + p.rowBits + 25 + 1
  private val rowsPerBlockShift = log2Ceil(p.rowsPerBlock)

  val io = IO(new Bundle {
    val clear = Input(Bool())
    val start = Input(Bool())
    val stepExponentOffset = Input(UInt(9.W))
    val in = Flipped(Decoupled(new FlowSZAnalysisBeat(p)))
    val block = Decoupled(new FlowSZSelectedBlock)
    val tileHeader = Decoupled(new FlowSZTileHeaderWrite)
    val done = Valid(new FlowSZFrameDone)
    val quantizerError = Output(Bool())
    val selectedIntMin = Output(Bool())
    val busy = Output(Bool())
  })

  // Replicate the frame clear at a registered lane boundary.  A single
  // dynamic reset net across all quantizer stages becomes a dominant routed
  // path at 16 lanes; these branches keep each reset tree physically local.
  private val quantizerClear =
    RegInit(VecInit(Seq.fill(p.inputLanes)(true.B)))
  quantizerClear.foreach(_ := io.clear)
  dontTouch(quantizerClear)
  private val quantizers = Seq.tabulate(p.inputLanes) { lane =>
    withReset(reset.asBool || quantizerClear(lane)) {
      Module(new FlowSZPowerOfTwoQuantizerPipeline(tagWidth))
    }
  }

  private val residualValid = RegInit(false.B)
  private val residualReg = Reg(new FlowSZResidualBeat(p))
  private val laneRateValid = RegInit(false.B)
  private val laneRateReg = Reg(new FlowSZLaneRateBeat(p))
  private val groupRateValid = RegInit(false.B)
  private val groupRateReg = Reg(new FlowSZGroupRateBeat(p))
  private val rateValid = RegInit(false.B)
  private val rateReg = Reg(new FlowSZRateBeat(p))
  private val summaryValid = RegInit(false.B)
  private val summaryReg = Reg(new FlowSZBlockSummary)
  private val deltaValid = RegInit(false.B)
  private val deltaReg = Reg(new FlowSZAnchorDeltas)
  private val metricsValid = RegInit(false.B)
  private val metricsReg = Reg(new FlowSZAnchorMetrics)
  private val candidateValid = RegInit(false.B)
  private val candidateReg = Reg(new FlowSZBlockCandidates)
  private val choiceValid = RegInit(false.B)
  private val choiceReg = Reg(new FlowSZAnchorChoice)
  private val decisionValid = RegInit(false.B)
  private val decisionReg = Reg(new FlowSZBlockDecision)
  private val quantizerErrorReg = RegInit(false.B)

  private val previous1 = RegInit(0.U(32.W))
  private val previous2 = RegInit(0.U(32.W))
  private val partialValues = BlockValues - p.inputLanes
  private val partialLz1 = Reg(Vec(partialValues, UInt(32.W)))
  private val partialLz2 = Reg(Vec(partialValues, UInt(32.W)))
  private val accumulatedLz1Rate = RegInit(0.U(5.W))
  private val accumulatedLz2Rate = RegInit(0.U(5.W))
  private val accumulatedLz1IntMin = RegInit(false.B)
  private val accumulatedLz2IntMin = RegInit(false.B)
  private val accumulatedLz1TailRate = RegInit(0.U(5.W))
  private val accumulatedLz2TailRate = RegInit(0.U(5.W))
  private val accumulatedLz1TailIntMin = RegInit(false.B)
  private val accumulatedLz2TailIntMin = RegInit(false.B)
  private val tileQ0 = Reg(UInt(32.W))
  private val tileQ1 = Reg(UInt(32.W))
  private val tileHeaderBytes = Reg(Vec(BlocksPerTile, UInt(8.W)))
  private val tileAnchor = Reg(UInt(32.W))
  private val tileAnchored = RegInit(false.B)
  private val tileHeaderEndAddress = Reg(UInt(64.W))
  private val tileBase = RegInit(GlobalHeaderBytes.U(64.W))
  private val payloadCursor = RegInit(GlobalHeaderBytes.U(64.W))
  private val addressValid = RegInit(false.B)
  private val addressReg = Reg(UInt(64.W))
  private val doneValid = RegInit(false.B)
  private val doneBytes = RegInit(0.U(64.W))
  private val doneTiles = RegInit(0.U(25.W))

  private val rateRowInBlock =
    if (rowsPerBlockShift == 0) 0.U
    else rateReg.row(rowsPerBlockShift - 1, 0)
  private val rateBlock =
    (rateReg.row >> rowsPerBlockShift)(2, 0)
  private val firstRowOfBlock = rateRowInBlock === 0.U
  private val lastRowOfBlock = rateRowInBlock === (p.rowsPerBlock - 1).U

  private val fullLz1Rate = Mux(
    firstRowOfBlock,
    rateReg.lz1Rate,
    maxU(accumulatedLz1Rate, rateReg.lz1Rate)
  )
  private val fullLz2Rate = Mux(
    firstRowOfBlock,
    rateReg.lz2Rate,
    maxU(accumulatedLz2Rate, rateReg.lz2Rate)
  )
  private val fullLz1IntMin = Mux(
    firstRowOfBlock,
    rateReg.lz1IntMin,
    accumulatedLz1IntMin || rateReg.lz1IntMin
  )
  private val fullLz2IntMin = Mux(
    firstRowOfBlock,
    rateReg.lz2IntMin,
    accumulatedLz2IntMin || rateReg.lz2IntMin
  )
  private val fullLz1TailRate = Mux(
    firstRowOfBlock,
    rateReg.lz1TailRate,
    maxU(accumulatedLz1TailRate, rateReg.lz1TailRate)
  )
  private val fullLz2TailRate = Mux(
    firstRowOfBlock,
    rateReg.lz2TailRate,
    maxU(accumulatedLz2TailRate, rateReg.lz2TailRate)
  )
  private val fullLz1TailIntMin = Mux(
    firstRowOfBlock,
    rateReg.lz1TailIntMin,
    accumulatedLz1TailIntMin || rateReg.lz1TailIntMin
  )
  private val fullLz2TailIntMin = Mux(
    firstRowOfBlock,
    rateReg.lz2TailIntMin,
    accumulatedLz2TailIntMin || rateReg.lz2TailIntMin
  )

  // Stage A input: assemble the completed block while the last row is in the
  // rate register.  The full block and accumulated rates are registered into
  // summaryReg before any anchor/mode comparison is attempted.
  private val blockLz1 = Wire(Vec(BlockValues, UInt(32.W)))
  private val blockLz2 = Wire(Vec(BlockValues, UInt(32.W)))
  private val currentRowBase = (p.rowsPerBlock - 1) * p.inputLanes
  for (index <- 0 until BlockValues) {
    if (index >= currentRowBase) {
      blockLz1(index) := rateReg.lz1(index - currentRowBase)
      blockLz2(index) := rateReg.lz2(index - currentRowBase)
    } else {
      blockLz1(index) := partialLz1(index)
      blockLz2(index) := partialLz2(index)
    }
  }

  // Stage B: form the three rate/size candidates from a registered summary.
  // Delta magnitude/rate generation is deliberately separated from the final
  // candidate comparison to shorten the comparison path.
  private val summaryDelta = (summaryReg.q1 - summaryReg.q0)(31, 0)
  private val summaryHalfDeltaSigned = Wire(SInt(32.W))
  summaryHalfDeltaSigned := summaryDelta.asSInt >> 1
  private val summaryHalfDelta = summaryHalfDeltaSigned.asUInt
  private val summaryOtherHalf = (summaryDelta - summaryHalfDelta)(31, 0)
  private val deltaRate =
    rateFromMagnitude(magnitudeIgnoringIntMin(deltaReg.delta))
  private val halfRate =
    rateFromMagnitude(magnitudeIgnoringIntMin(deltaReg.halfDelta))
  private val otherHalfRate =
    rateFromMagnitude(magnitudeIgnoringIntMin(deltaReg.otherHalf))

  private def selectedMode(
      rate1: UInt,
      invalid1: Bool,
      rate2: UInt,
      invalid2: Bool
  ): (Bool, UInt, UInt, Bool) = {
    val words1 = recordWords(rate1)
    val words2 = recordWords(rate2)
    val choose2 = !invalid2 && (invalid1 || words2 < words1)
    val rate = Mux(choose2, rate2, rate1)
    val words = Mux(choose2, words2, words1)
    val invalid = invalid1 && invalid2
    (choose2, rate, words, invalid)
  }

  private val plain = selectedMode(
    metricsReg.lz1Rate,
    metricsReg.lz1IntMin,
    metricsReg.lz2Rate,
    metricsReg.lz2IntMin
  )
  private val q0Candidate = selectedMode(
    metricsReg.lz1TailRate,
    metricsReg.lz1TailIntMin,
    maxU(metricsReg.lz2TailRate, metricsReg.deltaRate),
    metricsReg.lz2TailIntMin || isIntMin(metricsReg.delta)
  )
  private val balancedCandidate = selectedMode(
    maxU(metricsReg.lz1TailRate, metricsReg.halfRate),
    metricsReg.lz1TailIntMin || isIntMin(metricsReg.halfDelta),
    maxU(
      metricsReg.lz2TailRate,
      maxU(metricsReg.halfRate, metricsReg.otherHalfRate)
    ),
    metricsReg.lz2TailIntMin || isIntMin(metricsReg.halfDelta) ||
      isIntMin(metricsReg.otherHalf)
  )
  // Stage C: choose predictor and anchor from registered candidates.  Its
  // result is registered again before residual selection and addressing.
  private val chooseBalanced = !candidateReg.balancedAnchor.invalid &&
    (candidateReg.q0Anchor.invalid ||
      candidateReg.balancedAnchor.words < candidateReg.q0Anchor.words)
  private val chooseAnchor = !choiceReg.anchor.invalid &&
    (choiceReg.plain.invalid || choiceReg.anchor.words + 1.U < choiceReg.plain.words)
  private val isChoiceBlockZero = choiceReg.block === 0.U
  private val chosenLz2 = Mux(
    isChoiceBlockZero && chooseAnchor,
    choiceReg.anchor.useLz2,
    choiceReg.plain.useLz2
  )
  private val chosenRate = Mux(
    isChoiceBlockZero && chooseAnchor,
    choiceReg.anchor.rate,
    choiceReg.plain.rate
  )
  private val chosenInvalid = Mux(
    isChoiceBlockZero && chooseAnchor,
    choiceReg.anchor.invalid,
    choiceReg.plain.invalid
  )

  // Stage D: select the already-decided residual vector and commit its exact
  // absolute address.  No rate trees or anchor comparisons remain here.
  private val isDecisionBlockZero = decisionReg.block === 0.U
  private val chosenResiduals = Wire(Vec(BlockValues, UInt(32.W)))
  for (index <- 0 until BlockValues) {
    val ordinary = Mux(
      decisionReg.useLz2,
      decisionReg.lz2(index),
      decisionReg.lz1(index)
    )
    val anchoredSpecial = if (index == 0) {
      decisionReg.anchoredResidual0
    } else if (index == 1) {
      decisionReg.anchoredResidual1
    } else ordinary
    chosenResiduals(index) := Mux(
      decisionReg.anchored && index.U < 2.U,
      anchoredSpecial,
      ordinary
    )
  }

  private val anchorForTile =
    Mux(isDecisionBlockZero, decisionReg.anchor, tileAnchor)
  private val anchoredForTile =
    Mux(isDecisionBlockZero, decisionReg.anchored, tileAnchored)
  private val headerBytesThisTile = Mux(anchoredForTile, 12.U, 8.U)
  private val nextRecordAddress = Mux(
    isDecisionBlockZero,
    tileBase + headerBytesThisTile,
    payloadCursor
  )
  private val recordAddress = addressReg
  private val chosenWords = recordWords(decisionReg.rate)
  private val recordEnd = recordAddress + (chosenWords.pad(64) << 2)
  private val descriptor = decisionReg.rate.pad(8) |
    Mux(decisionReg.useLz2, Lz2Flag.U(8.W), 0.U) |
    Mux(decisionReg.anchored, AnchorFlag.U(8.W), 0.U)

  private val completedHeaderBytes = Wire(Vec(BlocksPerTile, UInt(8.W)))
  for (block <- 0 until BlocksPerTile) {
    completedHeaderBytes(block) := Mux(
      decisionReg.block === block.U,
      descriptor,
      tileHeaderBytes(block)
    )
  }
  private val completedHeader = Cat(completedHeaderBytes.reverse)

  private val needsRecord =
    decisionValid && !decisionReg.invalid && decisionReg.rate =/= 0.U
  private val completesTile =
    decisionValid && decisionReg.block === (BlocksPerTile - 1).U
  private val commitReady = !decisionValid || decisionReg.invalid ||
    (addressValid && (!needsRecord || io.block.ready) &&
      (!completesTile || io.tileHeader.ready))
  private val commitFire = decisionValid && commitReady
  private val decisionStageReady = !decisionValid || commitReady
  private val choiceStageReady = !choiceValid || decisionStageReady
  private val candidateStageReady = !candidateValid || choiceStageReady
  private val metricsStageReady = !metricsValid || candidateStageReady
  // A block completes at most every two cycles (32 values / 16 lanes).  Hold
  // its wide residual payload in summaryReg while the narrow delta stage uses
  // the otherwise idle cycle, then replace the summary on the metrics transfer.
  private val summaryTransfer =
    summaryValid && deltaValid && metricsStageReady
  private val summaryStageReady = !summaryValid || summaryTransfer
  private val rateConsumeReady = !lastRowOfBlock || summaryStageReady
  private val rateFire = rateValid && rateConsumeReady

  io.block.valid := addressValid && needsRecord &&
    (!completesTile || io.tileHeader.ready)
  io.block.bits.residuals := chosenResiduals
  io.block.bits.rate := decisionReg.rate
  io.block.bits.address := recordAddress

  io.tileHeader.valid := addressValid && completesTile && !chosenInvalid &&
    (!needsRecord || io.block.ready)
  io.tileHeader.bits.address := tileBase
  io.tileHeader.bits.endAddress := tileHeaderEndAddress
  io.tileHeader.bits.descriptors := completedHeader
  io.tileHeader.bits.anchor := anchorForTile
  io.tileHeader.bits.anchored := anchoredForTile

  io.selectedIntMin := commitFire && decisionReg.invalid

  private val rateStageReady = !rateValid || rateConsumeReady
  private val groupRateStageReady = !groupRateValid || rateStageReady
  private val laneRateStageReady = !laneRateValid || groupRateStageReady
  private val residualStageReady = !residualValid || laneRateStageReady
  private val quantizerValids = VecInit(quantizers.map(_.io.out.valid))
  // All lanes receive the same valid and the same downstream ready, so their
  // elastic state is identical by construction.  Use lane zero as the shared
  // lockstep control instead of reducing every lane's ready/valid back into
  // every other lane.  The old cross-coupling put one resultValid through six
  // LUT levels into another lane's decode clock enable.
  private val quantizerValid = quantizers.head.io.out.valid
  private val anyQuantizerInvalid =
    VecInit(quantizers.map(_.io.out.bits.invalid)).asUInt.orR
  private val quantized = VecInit(quantizers.map(_.io.out.bits.q.asUInt))
  private val quantTag = quantizers.head.io.out.bits.tag
  private val quantRow = quantTag(p.rowBits - 1, 0)
  private val quantTile = quantTag(p.rowBits + 24, p.rowBits)
  private val quantLastFrameTile = quantTag(p.rowBits + 25)

  for (quantizer <- quantizers) {
    quantizer.io.out.ready := residualStageReady
  }
  private val quantizerFire = quantizerValid && residualStageReady
  private val successfulQuantizerFire = quantizerFire && !anyQuantizerInvalid
  io.quantizerError := quantizerErrorReg

  when(quantizerValid) {
    for (lane <- 1 until p.inputLanes) {
      assert(
        quantizerValids(lane),
        "FlowSZ quantizer lanes lost atomic valid alignment"
      )
      assert(
        quantizers(lane).io.out.bits.tag(tagWidth - 2, 0) ===
          quantTag(tagWidth - 2, 0),
        "FlowSZ quantizer tags are misaligned"
      )
    }
  }

  private val firstQRow = quantRow === 0.U
  private val prior1 = Mux(firstQRow, 0.U, previous1)
  private val prior2 = Mux(firstQRow, 0.U, previous2)
  private val nextLz1 = Wire(Vec(p.inputLanes, UInt(32.W)))
  private val nextLz2 = Wire(Vec(p.inputLanes, UInt(32.W)))
  for (lane <- 0 until p.inputLanes) {
    val predictor1 = if (lane == 0) prior1 else quantized(lane - 1)
    val predictor2 = if (lane == 0) prior2
    else if (lane == 1) prior1
    else quantized(lane - 2)
    nextLz1(lane) := (quantized(lane) - predictor1)(31, 0)
    nextLz2(lane) :=
      (quantized(lane) - ((predictor1 << 1) - predictor2))(31, 0)
  }

  private val rateGroups = p.inputLanes / 4
  private val residualRowZero = residualReg.row === 0.U
  private val lz1LaneMagnitudes =
    residualReg.lz1.map(magnitudeIgnoringIntMin)
  private val lz2LaneMagnitudes =
    residualReg.lz2.map(magnitudeIgnoringIntMin)
  private val lz1TailLaneMagnitudes = Wire(Vec(p.inputLanes, UInt(32.W)))
  private val lz2TailLaneMagnitudes = Wire(Vec(p.inputLanes, UInt(32.W)))
  private val lz1TailLaneIntMin = Wire(Vec(p.inputLanes, Bool()))
  private val lz2TailLaneIntMin = Wire(Vec(p.inputLanes, Bool()))
  for (lane <- 0 until p.inputLanes) {
    lz1TailLaneMagnitudes(lane) := Mux(
      residualRowZero && lane.U === 0.U,
      0.U,
      lz1LaneMagnitudes(lane)
    )
    lz2TailLaneMagnitudes(lane) := Mux(
      residualRowZero && lane.U < 2.U,
      0.U,
      lz2LaneMagnitudes(lane)
    )
    lz1TailLaneIntMin(lane) := isIntMin(residualReg.lz1(lane)) &&
      !(residualRowZero && lane.U === 0.U)
    lz2TailLaneIntMin(lane) := isIntMin(residualReg.lz2(lane)) &&
      !(residualRowZero && lane.U < 2.U)
  }
  private val lz1GroupMagnitudes = VecInit((0 until rateGroups).map { group =>
    orTree((0 until 4).map(lane => lz1LaneMagnitudes(group * 4 + lane)))
  })
  private val lz2GroupMagnitudes = VecInit((0 until rateGroups).map { group =>
    orTree((0 until 4).map(lane => lz2LaneMagnitudes(group * 4 + lane)))
  })
  private val lz1TailGroupMagnitudes = VecInit((0 until rateGroups).map { group =>
    orTree((0 until 4).map(lane => lz1TailLaneMagnitudes(group * 4 + lane)))
  })
  private val lz2TailGroupMagnitudes = VecInit((0 until rateGroups).map { group =>
    orTree((0 until 4).map(lane => lz2TailLaneMagnitudes(group * 4 + lane)))
  })
  private val lz1GroupIntMin = VecInit((0 until rateGroups).map { group =>
    VecInit((0 until 4).map(lane =>
      isIntMin(residualReg.lz1(group * 4 + lane))
    )).asUInt.orR
  }).asUInt
  private val lz2GroupIntMin = VecInit((0 until rateGroups).map { group =>
    VecInit((0 until 4).map(lane =>
      isIntMin(residualReg.lz2(group * 4 + lane))
    )).asUInt.orR
  }).asUInt
  private val lz1TailGroupIntMin = VecInit((0 until rateGroups).map { group =>
    lz1TailLaneIntMin.slice(group * 4, group * 4 + 4).reduce(_ || _)
  }).asUInt
  private val lz2TailGroupIntMin = VecInit((0 until rateGroups).map { group =>
    lz2TailLaneIntMin.slice(group * 4, group * 4 + 4).reduce(_ || _)
  }).asUInt

  private val combinedLz1Magnitude = orTree(laneRateReg.lz1GroupMagnitudes)
  private val combinedLz2Magnitude = orTree(laneRateReg.lz2GroupMagnitudes)
  private val combinedLz1TailMagnitude =
    orTree(laneRateReg.lz1TailGroupMagnitudes)
  private val combinedLz2TailMagnitude =
    orTree(laneRateReg.lz2TailGroupMagnitudes)
  private val beatLz1Rate = rateFromMagnitude(groupRateReg.lz1Magnitude)
  private val beatLz2Rate = rateFromMagnitude(groupRateReg.lz2Magnitude)
  private val beatLz1TailRate =
    rateFromMagnitude(groupRateReg.lz1TailMagnitude)
  private val beatLz2TailRate =
    rateFromMagnitude(groupRateReg.lz2TailMagnitude)

  io.in.ready := quantizers.head.io.in.ready
  for (lane <- 0 until p.inputLanes) {
    quantizers(lane).io.in.valid := io.in.valid
    quantizers(lane).io.in.bits.value := io.in.bits.values(lane)
    quantizers(lane).io.in.bits.stepExponentOffset := io.stepExponentOffset
    quantizers(lane).io.in.bits.tag := Cat(
      io.in.bits.realMask(lane),
      io.in.bits.lastFrameTile,
      io.in.bits.tile,
      io.in.bits.row
    )
  }

  when(io.clear || io.start) {
    residualValid := false.B
    laneRateValid := false.B
    groupRateValid := false.B
    rateValid := false.B
    summaryValid := false.B
    deltaValid := false.B
    metricsValid := false.B
    candidateValid := false.B
    choiceValid := false.B
    decisionValid := false.B
    quantizerErrorReg := false.B
    previous1 := 0.U
    previous2 := 0.U
    accumulatedLz1Rate := 0.U
    accumulatedLz2Rate := 0.U
    accumulatedLz1IntMin := false.B
    accumulatedLz2IntMin := false.B
    accumulatedLz1TailRate := 0.U
    accumulatedLz2TailRate := 0.U
    accumulatedLz1TailIntMin := false.B
    accumulatedLz2TailIntMin := false.B
    tileAnchored := false.B
    tileBase := GlobalHeaderBytes.U
    payloadCursor := GlobalHeaderBytes.U
    addressValid := false.B
    doneValid := false.B
    doneBytes := 0.U
    doneTiles := 0.U
  }.otherwise {
    when(commitFire) {
      addressValid := false.B
    }
    when(decisionValid && !decisionReg.invalid && !addressValid) {
      addressReg := nextRecordAddress
      when(isDecisionBlockZero) {
        tileHeaderEndAddress := nextRecordAddress
      }
      addressValid := true.B
    }

    when(residualStageReady) {
      residualValid := quantizerFire
      when(quantizerFire) {
        residualReg.row := quantRow
        residualReg.tile := quantTile
        residualReg.lastFrameTile := quantLastFrameTile
        residualReg.q0 := quantized(0)
        residualReg.q1 := quantized(1)
        residualReg.lz1 := nextLz1
        residualReg.lz2 := nextLz2
      }
    }
    quantizerErrorReg := quantizerFire && anyQuantizerInvalid
    when(successfulQuantizerFire) {
      previous1 := quantized(p.inputLanes - 1)
      previous2 := quantized(p.inputLanes - 2)
    }

    when(laneRateStageReady) {
      laneRateValid := residualValid
      when(residualValid) {
        laneRateReg.row := residualReg.row
        laneRateReg.tile := residualReg.tile
        laneRateReg.lastFrameTile := residualReg.lastFrameTile
        laneRateReg.q0 := residualReg.q0
        laneRateReg.q1 := residualReg.q1
        laneRateReg.lz1 := residualReg.lz1
        laneRateReg.lz2 := residualReg.lz2
        laneRateReg.lz1GroupMagnitudes := lz1GroupMagnitudes
        laneRateReg.lz2GroupMagnitudes := lz2GroupMagnitudes
        laneRateReg.lz1TailGroupMagnitudes := lz1TailGroupMagnitudes
        laneRateReg.lz2TailGroupMagnitudes := lz2TailGroupMagnitudes
        laneRateReg.lz1GroupIntMin := lz1GroupIntMin
        laneRateReg.lz2GroupIntMin := lz2GroupIntMin
        laneRateReg.lz1TailGroupIntMin := lz1TailGroupIntMin
        laneRateReg.lz2TailGroupIntMin := lz2TailGroupIntMin
      }
    }

    when(groupRateStageReady) {
      groupRateValid := laneRateValid
      when(laneRateValid) {
        groupRateReg.row := laneRateReg.row
        groupRateReg.tile := laneRateReg.tile
        groupRateReg.lastFrameTile := laneRateReg.lastFrameTile
        groupRateReg.q0 := laneRateReg.q0
        groupRateReg.q1 := laneRateReg.q1
        groupRateReg.lz1 := laneRateReg.lz1
        groupRateReg.lz2 := laneRateReg.lz2
        groupRateReg.lz1Magnitude := combinedLz1Magnitude
        groupRateReg.lz2Magnitude := combinedLz2Magnitude
        groupRateReg.lz1TailMagnitude := combinedLz1TailMagnitude
        groupRateReg.lz2TailMagnitude := combinedLz2TailMagnitude
        groupRateReg.lz1IntMin := laneRateReg.lz1GroupIntMin.orR
        groupRateReg.lz2IntMin := laneRateReg.lz2GroupIntMin.orR
        groupRateReg.lz1TailIntMin := laneRateReg.lz1TailGroupIntMin.orR
        groupRateReg.lz2TailIntMin := laneRateReg.lz2TailGroupIntMin.orR
      }
    }

    when(rateStageReady) {
      rateValid := groupRateValid
      when(groupRateValid) {
        rateReg.row := groupRateReg.row
        rateReg.tile := groupRateReg.tile
        rateReg.lastFrameTile := groupRateReg.lastFrameTile
        rateReg.q0 := groupRateReg.q0
        rateReg.q1 := groupRateReg.q1
        rateReg.lz1 := groupRateReg.lz1
        rateReg.lz2 := groupRateReg.lz2
        rateReg.lz1Rate := beatLz1Rate
        rateReg.lz2Rate := beatLz2Rate
        rateReg.lz1IntMin := groupRateReg.lz1IntMin
        rateReg.lz2IntMin := groupRateReg.lz2IntMin
        rateReg.lz1TailRate := beatLz1TailRate
        rateReg.lz2TailRate := beatLz2TailRate
        rateReg.lz1TailIntMin := groupRateReg.lz1TailIntMin
        rateReg.lz2TailIntMin := groupRateReg.lz2TailIntMin
      }
    }

    when(summaryStageReady) {
      summaryValid := rateFire && lastRowOfBlock
      when(rateFire && lastRowOfBlock) {
        summaryReg.block := rateBlock
        summaryReg.tile := rateReg.tile
        summaryReg.lastFrameTile := rateReg.lastFrameTile
        summaryReg.q0 := tileQ0
        summaryReg.q1 := tileQ1
        summaryReg.lz1 := blockLz1
        summaryReg.lz2 := blockLz2
        summaryReg.lz1Rate := fullLz1Rate
        summaryReg.lz2Rate := fullLz2Rate
        summaryReg.lz1IntMin := fullLz1IntMin
        summaryReg.lz2IntMin := fullLz2IntMin
        summaryReg.lz1TailRate := fullLz1TailRate
        summaryReg.lz2TailRate := fullLz2TailRate
        summaryReg.lz1TailIntMin := fullLz1TailIntMin
        summaryReg.lz2TailIntMin := fullLz2TailIntMin
      }
    }

    when(!deltaValid) {
      when(summaryValid) {
        deltaValid := true.B
        deltaReg.q0 := summaryReg.q0
        deltaReg.balancedAnchorValue :=
          (summaryReg.q0 - summaryHalfDelta)(31, 0)
        deltaReg.delta := summaryDelta
        deltaReg.halfDelta := summaryHalfDelta
        deltaReg.otherHalf := summaryOtherHalf
      }
    }.elsewhen(metricsStageReady) {
      deltaValid := false.B
    }

    when(metricsStageReady) {
      metricsValid := deltaValid && summaryValid
      when(deltaValid && summaryValid) {
        metricsReg.block := summaryReg.block
        metricsReg.tile := summaryReg.tile
        metricsReg.lastFrameTile := summaryReg.lastFrameTile
        metricsReg.lz1 := summaryReg.lz1
        metricsReg.lz2 := summaryReg.lz2
        metricsReg.lz1Rate := summaryReg.lz1Rate
        metricsReg.lz2Rate := summaryReg.lz2Rate
        metricsReg.lz1IntMin := summaryReg.lz1IntMin
        metricsReg.lz2IntMin := summaryReg.lz2IntMin
        metricsReg.lz1TailRate := summaryReg.lz1TailRate
        metricsReg.lz2TailRate := summaryReg.lz2TailRate
        metricsReg.lz1TailIntMin := summaryReg.lz1TailIntMin
        metricsReg.lz2TailIntMin := summaryReg.lz2TailIntMin
        metricsReg.q0 := deltaReg.q0
        metricsReg.balancedAnchorValue := deltaReg.balancedAnchorValue
        metricsReg.delta := deltaReg.delta
        metricsReg.halfDelta := deltaReg.halfDelta
        metricsReg.otherHalf := deltaReg.otherHalf
        metricsReg.deltaRate := deltaRate
        metricsReg.halfRate := halfRate
        metricsReg.otherHalfRate := otherHalfRate
      }
    }

    when(candidateStageReady) {
      candidateValid := metricsValid
      when(metricsValid) {
        candidateReg.block := metricsReg.block
        candidateReg.tile := metricsReg.tile
        candidateReg.lastFrameTile := metricsReg.lastFrameTile
        candidateReg.lz1 := metricsReg.lz1
        candidateReg.lz2 := metricsReg.lz2
        candidateReg.plain.useLz2 := plain._1
        candidateReg.plain.rate := plain._2
        candidateReg.plain.words := plain._3
        candidateReg.plain.invalid := plain._4
        candidateReg.q0Anchor.useLz2 := q0Candidate._1
        candidateReg.q0Anchor.rate := q0Candidate._2
        candidateReg.q0Anchor.words := q0Candidate._3
        candidateReg.q0Anchor.invalid := q0Candidate._4
        candidateReg.balancedAnchor.useLz2 := balancedCandidate._1
        candidateReg.balancedAnchor.rate := balancedCandidate._2
        candidateReg.balancedAnchor.words := balancedCandidate._3
        candidateReg.balancedAnchor.invalid := balancedCandidate._4
        candidateReg.q0 := metricsReg.q0
        candidateReg.balancedAnchorValue := metricsReg.balancedAnchorValue
        candidateReg.delta := metricsReg.delta
        candidateReg.halfDelta := metricsReg.halfDelta
        candidateReg.otherHalf := metricsReg.otherHalf
      }
    }

    when(choiceStageReady) {
      choiceValid := candidateValid
      when(candidateValid) {
        choiceReg.block := candidateReg.block
        choiceReg.tile := candidateReg.tile
        choiceReg.lastFrameTile := candidateReg.lastFrameTile
        choiceReg.lz1 := candidateReg.lz1
        choiceReg.lz2 := candidateReg.lz2
        choiceReg.plain := candidateReg.plain
        choiceReg.anchor := Mux(
          chooseBalanced,
          candidateReg.balancedAnchor,
          candidateReg.q0Anchor
        )
        choiceReg.balanced := chooseBalanced
        choiceReg.anchorValue := Mux(
          chooseBalanced,
          candidateReg.balancedAnchorValue,
          candidateReg.q0
        )
        choiceReg.delta := candidateReg.delta
        choiceReg.halfDelta := candidateReg.halfDelta
        choiceReg.otherHalf := candidateReg.otherHalf
      }
    }

    when(decisionStageReady) {
      decisionValid := choiceValid
      when(choiceValid) {
        decisionReg.block := choiceReg.block
        decisionReg.tile := choiceReg.tile
        decisionReg.lastFrameTile := choiceReg.lastFrameTile
        decisionReg.lz1 := choiceReg.lz1
        decisionReg.lz2 := choiceReg.lz2
        decisionReg.useLz2 := chosenLz2
        decisionReg.rate := chosenRate
        decisionReg.invalid := chosenInvalid
        decisionReg.anchored := isChoiceBlockZero && chooseAnchor
        decisionReg.anchor := choiceReg.anchorValue
        decisionReg.anchoredResidual0 :=
          Mux(choiceReg.balanced, choiceReg.halfDelta, 0.U)
        decisionReg.anchoredResidual1 := Mux(
          chosenLz2,
          Mux(choiceReg.balanced, choiceReg.otherHalf, choiceReg.delta),
          choiceReg.lz1(1)
        )
      }
    }

    when(rateFire) {
      when(rateReg.row === 0.U) {
        tileQ0 := rateReg.q0
        tileQ1 := rateReg.q1
      }
      when(!lastRowOfBlock) {
        val base = rateRowInBlock * p.inputLanes.U
        for (lane <- 0 until p.inputLanes) {
          partialLz1(base + lane.U) := rateReg.lz1(lane)
          partialLz2(base + lane.U) := rateReg.lz2(lane)
        }
      }
      when(firstRowOfBlock) {
        accumulatedLz1Rate := rateReg.lz1Rate
        accumulatedLz2Rate := rateReg.lz2Rate
        accumulatedLz1IntMin := rateReg.lz1IntMin
        accumulatedLz2IntMin := rateReg.lz2IntMin
        accumulatedLz1TailRate := rateReg.lz1TailRate
        accumulatedLz2TailRate := rateReg.lz2TailRate
        accumulatedLz1TailIntMin := rateReg.lz1TailIntMin
        accumulatedLz2TailIntMin := rateReg.lz2TailIntMin
      }.otherwise {
        accumulatedLz1Rate := fullLz1Rate
        accumulatedLz2Rate := fullLz2Rate
        accumulatedLz1IntMin := fullLz1IntMin
        accumulatedLz2IntMin := fullLz2IntMin
        accumulatedLz1TailRate := fullLz1TailRate
        accumulatedLz2TailRate := fullLz2TailRate
        accumulatedLz1TailIntMin := fullLz1TailIntMin
        accumulatedLz2TailIntMin := fullLz2TailIntMin
      }

    }

    when(commitFire && !decisionReg.invalid) {
      tileHeaderBytes(decisionReg.block) := descriptor
      when(isDecisionBlockZero) {
        tileAnchor := decisionReg.anchor
        tileAnchored := decisionReg.anchored
      }
      payloadCursor := recordEnd
      when(completesTile) {
        tileBase := recordEnd
        payloadCursor := recordEnd
        tileAnchored := false.B
        doneTiles := decisionReg.tile + 1.U
        when(decisionReg.lastFrameTile) {
          doneValid := true.B
          doneBytes := recordEnd
        }
      }
    }
  }

  io.done.valid := doneValid
  io.done.bits.compressedBytes := doneBytes
  io.done.bits.tiles := doneTiles
  io.busy := residualValid || laneRateValid || groupRateValid || rateValid || summaryValid ||
    metricsValid || candidateValid || choiceValid || decisionValid || quantizerValid ||
    addressValid || doneValid
}
