package flowsz.core

import chisel3._
import chisel3.util._
import flowsz.core.ErrorCode

private[core] object FlowSZFrameState extends ChiselEnum {
  val idle, startWriter, run, terminating, result = Value
}

/**
  * Final single-core FlowSZ architecture.
  *
  * Sixteen lanes share one frame controller, predictor history, block
  * analyzer, record packer, and addressed writer.  This is lane parallelism
  * inside one compressor core, not multicore replication.
  */
class FlowSZCore(val p: FlowSZParams = FlowSZParams())
    extends Module {
  import FlowSZConstants._
  import FlowSZMath._

  override def desiredName: String =
    if (p == FlowSZParams()) "FlowSZCore"
    else "FlowSZCore_" + p.inputLanes + "_" + p.writerBits

  val io = IO(new FlowSZCoreIO(p))

  private val State = FlowSZFrameState
  private val state = RegInit(State.idle)
  private val nReg = Reg(UInt(32.W))
  private val ebReg = Reg(UInt(32.W))
  private val capacityReg = Reg(UInt(64.W))
  private val numTilesReg = Reg(UInt(25.W))
  private val stepExponentOffsetReg = Reg(UInt(9.W))

  // Register the frame-level soft clear before it fans out through all lane
  // pipelines and queues.  Keeping error/capacity logic off this high-fanout
  // reset network is essential for physical timing closure.
  private val datapathClear = RegInit(true.B)
  private val analyzer = Module(new FlowSZBlockAnalyzer(p))
  private val packer = Module(new FlowSZRecordPacker(p))
  private val writer = Module(new FlowSZAddressWriter(p))
  private val analysisQueue = withReset(reset.asBool || datapathClear) {
    Module(
      new Queue(
        new FlowSZAnalysisBeat(p),
        2,
        pipe = false,
        flow = false
      )
    )
  }
  private val blockQueue = withReset(reset.asBool || datapathClear) {
    Module(
      new Queue(
        new FlowSZSelectedBlock,
        p.recordQueueDepth,
        pipe = false,
        flow = false
      )
    )
  }
  private val headerQueue = withReset(reset.asBool || datapathClear) {
    Module(
      new Queue(
        new FlowSZTileHeaderWrite,
        p.headerQueueDepth,
        pipe = false,
        flow = false
      )
    )
  }
  private val chunkArbiter = Module(new Arbiter(new FlowSZWriteChunk(p), 2))
  // The ordinary priority arbiter may change its choice while downstream is
  // stalled if a higher-priority header arrives.  This registered commit
  // boundary makes every externally visible Decoupled write immutable until
  // transfer.  Two entries absorb the tile-header/record burst.  `pipe =
  // false` is intentional: it prevents writer capacity/backpressure logic
  // from reaching the input capture controls when the boundary is full.
  private val chunkBuffer = withReset(reset.asBool || datapathClear) {
    Module(new Queue(new FlowSZWriteChunk(p), 2, pipe = false, flow = false))
  }

  analyzer.io.clear := datapathClear
  analyzer.io.start := state === State.startWriter && writer.io.start.fire
  analyzer.io.stepExponentOffset := stepExponentOffsetReg
  analyzer.io.in <> analysisQueue.io.deq
  packer.io.clear := datapathClear
  writer.io.clear := datapathClear

  blockQueue.io.enq <> analyzer.io.block
  packer.io.in <> blockQueue.io.deq
  headerQueue.io.enq <> analyzer.io.tileHeader
  chunkArbiter.io.in(0).valid := headerQueue.io.deq.valid
  headerQueue.io.deq.ready := chunkArbiter.io.in(0).ready
  chunkArbiter.io.in(0).bits.address := headerQueue.io.deq.bits.address
  chunkArbiter.io.in(0).bits.endAddress := headerQueue.io.deq.bits.endAddress
  chunkArbiter.io.in(0).bits.data.foreach(_ := 0.U)
  chunkArbiter.io.in(0).bits.data(0) :=
    headerQueue.io.deq.bits.descriptors(31, 0)
  chunkArbiter.io.in(0).bits.data(1) :=
    headerQueue.io.deq.bits.descriptors(63, 32)
  chunkArbiter.io.in(0).bits.data(2) := headerQueue.io.deq.bits.anchor
  chunkArbiter.io.in(0).bits.keepWords := Mux(
    headerQueue.io.deq.bits.anchored,
    7.U(p.writerWords.W),
    3.U(p.writerWords.W)
  )
  chunkArbiter.io.in(1) <> packer.io.out
  chunkBuffer.io.enq <> chunkArbiter.io.out
  writer.io.chunk <> chunkBuffer.io.deq
  io.write <> writer.io.write

  writer.io.start.valid := state === State.startWriter && !datapathClear
  writer.io.start.bits.n := nReg
  writer.io.start.bits.ebBits := ebReg
  writer.io.start.bits.numTiles := numTilesReg
  writer.io.start.bits.outputCapacityBytes := capacityReg

  private val inputRow = RegInit(0.U(p.rowBits.W))
  private val captureTile = RegInit(0.U(25.W))
  private val tilesBeforeLastReg = RegInit(0.U(25.W))
  private val captureLastTileReg = RegInit(false.B)
  private val allSamplesLaunched = RegInit(false.B)
  private val countWidth = math.max(1, log2Ceil(p.inputLanes + 1))
  private val laneShift = log2Ceil(p.inputLanes)
  private val beatsBeforeLastWidth = 32 - laneShift
  // Precompute the only partial-beat contract at configuration time.  During
  // streaming, a compact beat counter selects either the full-lane contract
  // or that final contract; no 32-bit sample subtract and prefix-mask decoder
  // remains on every input transfer.
  private val beatsBeforeLastReg =
    RegInit(0.U(beatsBeforeLastWidth.W))
  private val finalLaneCountReg = RegInit(0.U(countWidth.W))
  private val finalKeepReg = RegInit(0.U(p.inputLanes.W))
  private val expectedLaneCountReg = RegInit(0.U(countWidth.W))
  private val expectedKeepReg = RegInit(0.U(p.inputLanes.W))
  private val expectedLastReg = RegInit(false.B)
  private val needRealInputReg = RegInit(false.B)
  // Input-contract checks inspect all 16 lanes.  Capture their result at the
  // ingress boundary so raw source data cannot fan directly into the frame
  // controller, result muxes, and wide datapath clears in the same cycle.
  private val inputFaultValid = RegInit(false.B)
  private val inputFaultCode =
    RegInit(ErrorCode.None.U(ErrorCode.Width.W))

  private val needRealInput = needRealInputReg
  private val expectedLaneCount = expectedLaneCountReg
  private val expectedKeep = expectedKeepReg
  private val expectedLast = expectedLastReg
  private val inputMismatch = state === State.run && io.in.fire &&
    (io.in.bits.keep =/= expectedKeep || io.in.bits.last =/= expectedLast)
  private val nonFiniteLanes = VecInit((0 until p.inputLanes).map { lane =>
    expectedKeep(lane) && io.in.bits.values(lane)(30, 23).andR
  })
  private val sourceNonFinite = nonFiniteLanes.asUInt.orR
  private val inputFaultNow = inputMismatch
  private val inputAcceptable = !inputFaultNow
  private val captureReady =
    !inputFaultValid && !allSamplesLaunched && analysisQueue.io.enq.ready

  io.in.ready := state === State.run && captureReady && needRealInput
  analysisQueue.io.enq.valid := state === State.run && captureReady &&
    Mux(needRealInput, io.in.valid, true.B)
  for (lane <- 0 until p.inputLanes) {
    analysisQueue.io.enq.bits.values(lane) := Mux(
      needRealInput && expectedKeep(lane),
      io.in.bits.values(lane),
      0.U
    )
  }
  analysisQueue.io.enq.bits.realMask := Mux(needRealInput, expectedKeep, 0.U)
  analysisQueue.io.enq.bits.row := inputRow
  analysisQueue.io.enq.bits.tile := captureTile
  analysisQueue.io.enq.bits.lastFrameTile := captureLastTileReg
  // Register the wide 16-lane finite check in the queue payload.  A contract
  // mismatch retains priority when a malformed beat is also non-finite.
  analysisQueue.io.enq.bits.nonFinite :=
    sourceNonFinite && !inputMismatch

  private val sampleFire = analyzer.io.in.fire
  private val queuedInputNonFinite =
    sampleFire && analysisQueue.io.deq.bits.nonFinite
  private val launchFire = analysisQueue.io.enq.fire
  private val tileEnds =
    launchFire && inputRow === (p.rowsPerTile - 1).U
  private val frameEnds = tileEnds && captureLastTileReg

  private val allWorkDrained = analyzer.io.done.valid &&
    analysisQueue.io.count === 0.U &&
    blockQueue.io.count === 0.U && !packer.io.busy &&
    headerQueue.io.count === 0.U && !chunkArbiter.io.out.valid &&
    chunkBuffer.io.count === 0.U
  writer.io.finish.valid := state === State.run && allWorkDrained
  writer.io.finish.bits := analyzer.io.done.bits.compressedBytes

  private val datapathError = analyzer.io.quantizerError ||
    analyzer.io.selectedIntMin || writer.io.error.valid
  private val fatalNow = Wire(Bool())
  fatalNow := state =/= State.idle && state =/= State.result &&
    (io.abort || inputFaultValid || datapathError)
  writer.io.halt := state === State.terminating
  private val terminationBoundary =
    state === State.terminating && (!io.write.valid || io.write.ready)
  datapathClear := state === State.idle || state === State.result ||
    terminationBoundary

  private val totalCycles = RegInit(0.U(64.W))
  private val inputCycles = RegInit(0.U(64.W))
  private val sourceStallCycles = RegInit(0.U(64.W))
  private val inputBackpressureCycles = RegInit(0.U(64.W))
  private val paddingCycles = RegInit(0.U(64.W))
  private val analyzerBusyCycles = RegInit(0.U(64.W))
  private val packerBusyCycles = RegInit(0.U(64.W))
  private val outputCycles = RegInit(0.U(64.W))
  private val outputStallCycles = RegInit(0.U(64.W))
  private val acceptedValues = RegInit(0.U(32.W))
  private val launchedTiles = RegInit(0.U(25.W))
  private val emittedBeats = RegInit(0.U(64.W))
  private val emittedBytes = RegInit(0.U(64.W))
  private val firstInputCycle = RegInit(0.U(64.W))
  private val firstInputSeen = RegInit(false.B)

  private val resultSuccess = RegInit(false.B)
  private val resultError = RegInit(ErrorCode.None.U(ErrorCode.Width.W))
  private val resultCompressedBytes = RegInit(0.U(64.W))

  // Profiling is deliberately one cycle behind the functional handshakes.
  // This keeps wide keep/popcount and queue-ready logic out of the counter
  // enables while preserving exact event totals before frame completion.
  private val sampleEventValid = RegNext(sampleFire, false.B)
  private val sampleEventValues = RegEnable(
    PopCount(analyzer.io.in.bits.realMask),
    sampleFire
  )
  private val sampleEventPadding = RegEnable(
    p.inputLanes.U - PopCount(analyzer.io.in.bits.realMask),
    sampleFire
  )
  private val sampleEventRowZero = RegEnable(
    analyzer.io.in.bits.row === 0.U,
    sampleFire
  )
  private val writeEventValid = RegNext(io.write.fire, false.B)
  private val writeEventBytes = RegEnable(PopCount(io.write.bits.keep), io.write.fire)
  private val writeStallEvent =
    RegNext(io.write.valid && !io.write.ready, false.B)

  io.cfg.ready := state === State.idle
  io.result.valid := state === State.result
  io.result.bits.success := resultSuccess
  io.result.bits.error := resultError
  io.result.bits.compressedBytes := resultCompressedBytes
  io.result.bits.totalCycles := totalCycles
  io.result.bits.firstInputToDoneCycles :=
    Mux(firstInputSeen, totalCycles - firstInputCycle, 0.U)
  io.result.bits.inputCycles := inputCycles
  io.result.bits.sourceStallCycles := sourceStallCycles
  io.result.bits.inputBackpressureCycles := inputBackpressureCycles
  io.result.bits.paddingCycles := paddingCycles
  io.result.bits.finalizerBusyCycles := analyzerBusyCycles
  io.result.bits.replayBusyCycles := 0.U
  io.result.bits.packerBusyCycles := packerBusyCycles
  io.result.bits.outputCycles := outputCycles
  io.result.bits.outputStallCycles := outputStallCycles
  io.result.bits.tileBankStallCycles := 0.U
  io.result.bits.groupBankStallCycles := 0.U
  io.result.bits.acceptedValues := acceptedValues
  io.result.bits.launchedTiles := launchedTiles
  io.result.bits.emittedBeats := emittedBeats
  io.result.bits.emittedBytes := emittedBytes
  io.busy := state =/= State.idle

  private def clearCounters(): Unit = {
    totalCycles := 0.U
    inputCycles := 0.U
    sourceStallCycles := 0.U
    inputBackpressureCycles := 0.U
    paddingCycles := 0.U
    analyzerBusyCycles := 0.U
    packerBusyCycles := 0.U
    outputCycles := 0.U
    outputStallCycles := 0.U
    acceptedValues := 0.U
    launchedTiles := 0.U
    emittedBeats := 0.U
    emittedBytes := 0.U
    firstInputCycle := 0.U
    firstInputSeen := false.B
  }

  private val profileActive = state =/= State.idle && state =/= State.result
  when(profileActive) { totalCycles := totalCycles + 1.U }
  when(state === State.run && !allSamplesLaunched) {
    inputCycles := inputCycles + 1.U
  }
  when(
    state === State.run && captureReady && needRealInput &&
      io.in.ready && !io.in.valid
  ) {
    sourceStallCycles := sourceStallCycles + 1.U
  }
  when(state === State.run && needRealInput && io.in.valid && !io.in.ready) {
    inputBackpressureCycles := inputBackpressureCycles + 1.U
  }
  when(sampleEventValid) {
    paddingCycles := paddingCycles + sampleEventPadding
  }
  when(profileActive && analyzer.io.busy && !analyzer.io.done.valid) {
    analyzerBusyCycles := analyzerBusyCycles + 1.U
  }
  when(profileActive && packer.io.busy) {
    packerBusyCycles := packerBusyCycles + 1.U
  }
  when(profileActive && writer.io.busy) {
    outputCycles := outputCycles + 1.U
  }
  when(writeStallEvent) {
    outputStallCycles := outputStallCycles + 1.U
  }
  when(sampleEventValid && sampleEventValues.orR) {
    acceptedValues := acceptedValues + sampleEventValues
  }
  when(sampleEventValid && sampleEventRowZero) {
    launchedTiles := launchedTiles + 1.U
  }
  when(writeEventValid) {
    emittedBeats := emittedBeats + 1.U
    emittedBytes := emittedBytes + writeEventBytes
  }

  when(state === State.run) {
    when(inputFaultNow) {
      inputFaultValid := true.B
      inputFaultCode := ErrorCode.InputLengthMismatch.U
    }.elsewhen(queuedInputNonFinite) {
      inputFaultValid := true.B
      inputFaultCode := ErrorCode.InvalidInput.U
    }
    when(io.in.fire && inputAcceptable) {
      when(expectedLast) {
        beatsBeforeLastReg := 0.U
        expectedLaneCountReg := 0.U
        expectedKeepReg := 0.U
        expectedLastReg := false.B
        needRealInputReg := false.B
      }.otherwise {
        val nextIsLast = beatsBeforeLastReg === 1.U
        beatsBeforeLastReg := beatsBeforeLastReg - 1.U
        expectedLaneCountReg := Mux(
          nextIsLast,
          finalLaneCountReg,
          p.inputLanes.U(countWidth.W)
        )
        expectedKeepReg := Mux(
          nextIsLast,
          finalKeepReg,
          Fill(p.inputLanes, 1.U(1.W))
        )
        expectedLastReg := nextIsLast
      }
      when(!firstInputSeen) {
        firstInputSeen := true.B
        firstInputCycle := totalCycles
      }
    }
    when(launchFire) {
      when(tileEnds) {
        inputRow := 0.U
        when(frameEnds) {
          allSamplesLaunched := true.B
        }.otherwise {
          captureTile := captureTile + 1.U
          captureLastTileReg := tilesBeforeLastReg === 1.U
          tilesBeforeLastReg := tilesBeforeLastReg - 1.U
        }
      }.otherwise {
        inputRow := inputRow + 1.U
      }
    }
  }

  switch(state) {
    is(State.idle) {
      when(io.cfg.fire) {
        val nWide = Cat(0.U(1.W), io.cfg.bits.n)
        val tiles = ((nWide + 255.U) >> 8)(24, 0)
        val exponent = io.cfg.bits.ebBits(30, 23)
        val fraction = io.cfg.bits.ebBits(22, 0)
        val supportedSubnormalBound = exponent === 0.U &&
          fraction(22, 21).orR
        val supportedNormalBound = exponent >= 1.U && exponent <= 253.U
        val supportedPowerOfTwoBound = !io.cfg.bits.ebBits(31) &&
          (supportedSubnormalBound || supportedNormalBound)
        val configuredStepExponentOffset = Mux(
          exponent === 0.U,
          Mux(fraction(22), 23.U(9.W), 22.U(9.W)),
          exponent.pad(9) + 23.U
        )
        val initialLaneCount = Mux(
          io.cfg.bits.n >= p.inputLanes.U,
          p.inputLanes.U(countWidth.W),
          io.cfg.bits.n(countWidth - 1, 0)
        )
        val finalRemainder = io.cfg.bits.n(laneShift - 1, 0)
        val finalLaneCount = Mux(
          finalRemainder === 0.U,
          p.inputLanes.U(countWidth.W),
          finalRemainder.pad(countWidth)
        )
        val finalKeep = lowPrefixMask(finalLaneCount, p.inputLanes)
        val beatsBeforeLast =
          ((nWide - 1.U) >> laneShift)(beatsBeforeLastWidth - 1, 0)

        nReg := io.cfg.bits.n
        ebReg := io.cfg.bits.ebBits
        capacityReg := io.cfg.bits.outputCapacityBytes
        numTilesReg := tiles
        stepExponentOffsetReg := configuredStepExponentOffset
        beatsBeforeLastReg := beatsBeforeLast
        finalLaneCountReg := finalLaneCount
        finalKeepReg := finalKeep
        expectedLaneCountReg := initialLaneCount
        expectedKeepReg := lowPrefixMask(initialLaneCount, p.inputLanes)
        expectedLastReg := beatsBeforeLast === 0.U
        tilesBeforeLastReg := Mux(tiles === 0.U, 0.U, tiles - 1.U)
        captureLastTileReg := tiles === 1.U
        needRealInputReg := io.cfg.bits.n =/= 0.U
        inputFaultValid := false.B
        inputFaultCode := ErrorCode.None.U
        resultSuccess := false.B
        resultError := ErrorCode.None.U
        resultCompressedBytes := 0.U
        clearCounters()

        when(io.cfg.bits.version =/= FormatVersion.U) {
          resultError := ErrorCode.UnsupportedVersion.U
          state := State.result
        }.elsewhen(io.cfg.bits.n === 0.U) {
          resultError := ErrorCode.ZeroLength.U
          state := State.result
        }.elsewhen(io.cfg.bits.n > MaxFrameElements.U) {
          resultError := ErrorCode.FrameTooLarge.U
          state := State.result
        }.elsewhen(!supportedPowerOfTwoBound) {
          resultError := ErrorCode.InvalidErrorBound.U
          state := State.result
        }.elsewhen(io.cfg.bits.outputCapacityBytes < GlobalHeaderBytes.U) {
          resultError := ErrorCode.InsufficientCapacity.U
          state := State.result
        }.otherwise {
          state := State.startWriter
        }
      }
    }

    is(State.startWriter) {
      when(io.abort) {
        resultError := ErrorCode.Aborted.U
        state := State.terminating
      }.elsewhen(writer.io.start.fire) {
        inputRow := 0.U
        captureTile := 0.U
        allSamplesLaunched := false.B
        state := State.run
      }
    }

    is(State.run) {
      when(fatalNow) {
        resultSuccess := false.B
        resultCompressedBytes := 0.U
        resultError := Mux(
          io.abort,
          ErrorCode.Aborted.U,
          Mux(
            inputFaultValid,
            inputFaultCode,
            Mux(
              analyzer.io.quantizerError,
              ErrorCode.QuantizerOverflow.U,
              Mux(
                analyzer.io.selectedIntMin,
                ErrorCode.SelectedIntMin.U,
                writer.io.error.bits
              )
            )
          )
        )
        state := State.terminating
      }.elsewhen(writer.io.done.valid) {
        resultSuccess := true.B
        resultError := ErrorCode.None.U
        resultCompressedBytes := writer.io.done.bits
        state := State.terminating
      }
    }

    is(State.terminating) {
      when(!io.write.valid || io.write.ready) { state := State.result }
    }

    is(State.result) {
      when(io.result.fire) { state := State.idle }
    }
  }
}
