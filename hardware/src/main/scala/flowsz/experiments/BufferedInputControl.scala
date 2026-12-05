package flowsz.experiments

import chisel3._
import chisel3.util._
import flowsz.core.{
  FlowSZInputBeat,
  FlowSZParams,
  FlowSZCore,
  FlowSZCoreIO
}

/** A buffered-input control for the FlowSZ core.
  *
  * This module is deliberately not a new production compressor.  It places
  * three full-tile input banks ahead of the unmodified final core and permits
  * a tile to enter that core only after the entire tile has been captured.
  * Capture and replay overlap across banks, so the comparison does not use a
  * deliberately serial capture-then-replay schedule.  The codec, quantizer,
  * lane count, output writer, and emitted bytes remain identical.
  *
  * The control isolates two costs avoided by FlowSZ's block-local decision:
  * full-tile raw-value storage and the fill/replay scheduling boundary.
  */
class BufferedInputControl(
    val p: FlowSZParams = FlowSZParams(),
    val tileBanks: Int = 3,
    val replayQueueDepth: Int = 8
) extends Module {
  require(tileBanks >= 3, "matched replay control requires triple buffering")
  require(replayQueueDepth >= 4)

  override def desiredName: String = "BufferedInputControl"

  val io = IO(new FlowSZCoreIO(p))

  private val bankBits = math.max(1, log2Ceil(tileBanks))
  private val rowBits = p.rowBits
  private val core = Module(new FlowSZCore(p))
  private val memories = Seq.fill(tileBanks)(
    SyncReadMem(p.rowsPerTile, new FlowSZInputBeat(p))
  )

  private class BufferedBeat extends Bundle {
    val beat = new FlowSZInputBeat(p)
    val bank = UInt(bankBits.W)
    val tileLast = Bool()
  }

  private val active = RegInit(false.B)
  private val queueClear = RegInit(true.B)
  private val replayQueue = withReset(reset.asBool || queueClear) {
    Module(new Queue(new BufferedBeat, replayQueueDepth, pipe = false, flow = false))
  }

  core.io.cfg.valid := io.cfg.valid && !active
  core.io.cfg.bits := io.cfg.bits
  io.cfg.ready := !active && core.io.cfg.ready

  io.write <> core.io.write
  io.result <> core.io.result
  core.io.abort := io.abort
  io.busy := core.io.busy

  private val totalBeats = RegInit(0.U(29.W))
  private val capturedBeats = RegInit(0.U(29.W))
  private val captureBank = RegInit(0.U(bankBits.W))
  private val captureRow = RegInit(0.U(rowBits.W))
  private val bankFull = RegInit(VecInit(Seq.fill(tileBanks)(false.B)))
  private val bankRows = Reg(Vec(tileBanks, UInt((rowBits + 1).W)))

  private def nextBank(bank: UInt): UInt =
    Mux(bank === (tileBanks - 1).U, 0.U, bank + 1.U)

  private val capturePending = active && capturedBeats < totalBeats
  io.in.ready := capturePending && !bankFull(captureBank) && !io.abort
  private val captureFire = io.in.fire
  private val captureFinalBeat = capturedBeats + 1.U === totalBeats
  private val captureTileEnd = captureRow === (p.rowsPerTile - 1).U ||
    captureFinalBeat

  for (bank <- 0 until tileBanks) {
    when(captureFire && captureBank === bank.U) {
      memories(bank).write(captureRow, io.in.bits)
    }
  }

  private val issueBank = RegInit(0.U(bankBits.W))
  private val issueRow = RegInit(0.U(rowBits.W))
  private val issueFinalRow = bankRows(issueBank) - 1.U
  private val issueTileLast = issueRow === issueFinalRow
  // Count the synchronous read in flight as occupied queue space.  This is a
  // credit boundary, so a downstream stall can never overwrite an unread
  // beat and does not create a combinational ready path into the memories.
  private val readInFlight = RegInit(false.B)
  private val availableCredit =
    replayQueue.io.count +& readInFlight.asUInt < replayQueueDepth.U
  private val readIssue = active && bankFull(issueBank) && availableCredit &&
    !io.abort

  private val readData = Wire(Vec(tileBanks, new FlowSZInputBeat(p)))
  for (bank <- 0 until tileBanks) {
    readData(bank) := memories(bank).read(
      issueRow,
      readIssue && issueBank === bank.U
    )
  }

  private val issuedBank = RegEnable(issueBank, readIssue)
  private val issuedTileLast = RegEnable(issueTileLast, readIssue)
  private val issuedValid = RegNext(readIssue, false.B)
  readInFlight := readIssue

  replayQueue.io.enq.valid := issuedValid
  replayQueue.io.enq.bits.beat := MuxLookup(
    issuedBank,
    0.U.asTypeOf(new FlowSZInputBeat(p)),
    (0 until tileBanks).map(bank => bank.U -> readData(bank))
  )
  replayQueue.io.enq.bits.bank := issuedBank
  replayQueue.io.enq.bits.tileLast := issuedTileLast
  when(issuedValid) {
    assert(replayQueue.io.enq.ready, "matched replay queue credit underflow")
  }

  core.io.in.valid := replayQueue.io.deq.valid
  core.io.in.bits := replayQueue.io.deq.bits.beat
  replayQueue.io.deq.ready := core.io.in.ready
  private val releaseBank = core.io.in.fire && replayQueue.io.deq.bits.tileLast
  private val releasedBank = replayQueue.io.deq.bits.bank

  when(io.cfg.fire) {
    val nWide = Cat(0.U(1.W), io.cfg.bits.n)
    totalBeats := ((nWide + (p.inputLanes - 1).U) >> log2Ceil(p.inputLanes))(28, 0)
    capturedBeats := 0.U
    captureBank := 0.U
    captureRow := 0.U
    issueBank := 0.U
    issueRow := 0.U
    bankFull.foreach(_ := false.B)
    active := true.B
    queueClear := false.B
  }

  when(active) {
    when(captureFire) {
      capturedBeats := capturedBeats + 1.U
      when(captureTileEnd) {
        bankRows(captureBank) := captureRow +& 1.U
        bankFull(captureBank) := true.B
        captureBank := nextBank(captureBank)
        captureRow := 0.U
      }.otherwise {
        captureRow := captureRow + 1.U
      }
    }
    when(readIssue) {
      when(issueTileLast) {
        issueBank := nextBank(issueBank)
        issueRow := 0.U
      }.otherwise {
        issueRow := issueRow + 1.U
      }
    }
    when(releaseBank) {
      bankFull(releasedBank) := false.B
    }
    when(io.result.fire) {
      active := false.B
      queueClear := true.B
      bankFull.foreach(_ := false.B)
    }
  }
}
