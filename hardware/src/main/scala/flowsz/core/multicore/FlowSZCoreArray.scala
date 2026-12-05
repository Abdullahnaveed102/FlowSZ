package flowsz.core.multicore

import chisel3._
import chisel3.util.Decoupled
import flowsz.core.FrameConfig
import flowsz.core.FrameResult
import flowsz.core.{
  FlowSZInputBeat,
  FlowSZMemoryWrite,
  FlowSZParams,
  FlowSZCore
}

/** Supported core-array sizes and physical grouping. */
object FlowSZMulticorePlan {
  final val TileSize = 4
  final val PlannedCoreCounts = Vector(2, 4, 8)

  def validateCoreCount(coreCount: Int): Unit =
    require(
      PlannedCoreCounts.contains(coreCount),
      s"coreCount must be one of ${PlannedCoreCounts.mkString(", ")}"
    )

  def tileCount(coreCount: Int): Int = {
    validateCoreCount(coreCount)
    (coreCount + TileSize - 1) / TileSize
  }

  def coresInTile(coreCount: Int, tileIndex: Int): Int = {
    require(tileIndex >= 0 && tileIndex < tileCount(coreCount))
    math.min(TileSize, coreCount - tileIndex * TileSize)
  }
}

/**
  * A fully sharded array boundary.
  *
  * FSZ frame length and output capacity are per-frame properties, so each
  * core deliberately retains its own configuration, input, write, result,
  * abort, and busy channels.  A stalled consumer can therefore backpressure
  * only its own compressor.  No output arbiter or array-wide ready reduction
  * is present in the steady-state datapath.
  */
class FlowSZCoreArrayIO(
    val p: FlowSZParams,
    val coreCount: Int
) extends Bundle {
  val cfg = Vec(coreCount, Flipped(Decoupled(new FrameConfig)))
  val in = Vec(coreCount, Flipped(Decoupled(new FlowSZInputBeat(p))))
  val write = Vec(coreCount, Decoupled(new FlowSZMemoryWrite(p)))
  val result = Vec(coreCount, Decoupled(new FrameResult))
  val abort = Input(Vec(coreCount, Bool()))
  val busy = Output(Vec(coreCount, Bool()))
}

/** Four or fewer FlowSZ cores with only tile-local wiring. */
private[multicore] final class FlowSZCoreTile(
    p: FlowSZParams,
    tileCoreCount: Int
) extends Module {
  require(tileCoreCount >= 1 && tileCoreCount <= FlowSZMulticorePlan.TileSize)

  val io = IO(new FlowSZCoreArrayIO(p, tileCoreCount))
  private val cores = Seq.fill(tileCoreCount)(Module(new FlowSZCore(p)))

  for ((core, index) <- cores.zipWithIndex) {
    core.io.cfg.valid := io.cfg(index).valid
    core.io.cfg.bits := io.cfg(index).bits
    io.cfg(index).ready := core.io.cfg.ready

    core.io.in.valid := io.in(index).valid
    core.io.in.bits := io.in(index).bits
    io.in(index).ready := core.io.in.ready

    io.write(index).valid := core.io.write.valid
    io.write(index).bits := core.io.write.bits
    core.io.write.ready := io.write(index).ready

    io.result(index).valid := core.io.result.valid
    io.result(index).bits := core.io.result.bits
    core.io.result.ready := io.result(index).ready

    core.io.abort := io.abort(index)
    io.busy(index) := core.io.busy
  }
}

/**
  * Functional multicore endpoint built from the FlowSZ core.
  *
  * The four-core hierarchy is a placement unit, not another compression
  * level.  It does not alter the FSZ2 stream produced by any core.
  */
final class FlowSZCoreArray(
    val coreCount: Int,
    val p: FlowSZParams = FlowSZParams()
) extends Module {
  FlowSZMulticorePlan.validateCoreCount(coreCount)

  override def desiredName: String =
    s"FlowSZCoreArray${coreCount}"

  private val tileCount = FlowSZMulticorePlan.tileCount(coreCount)
  private val tileCoreCounts = Vector.tabulate(tileCount) { tileIndex =>
    FlowSZMulticorePlan.coresInTile(coreCount, tileIndex)
  }

  val io = IO(new FlowSZCoreArrayIO(p, coreCount))
  private val tiles = tileCoreCounts.map { count =>
    Module(new FlowSZCoreTile(p, count))
  }

  private var coreOffset = 0
  for ((tile, tileIndex) <- tiles.zipWithIndex) {
    for (localIndex <- 0 until tileCoreCounts(tileIndex)) {
      val globalIndex = coreOffset + localIndex

      tile.io.cfg(localIndex).valid := io.cfg(globalIndex).valid
      tile.io.cfg(localIndex).bits := io.cfg(globalIndex).bits
      io.cfg(globalIndex).ready := tile.io.cfg(localIndex).ready

      tile.io.in(localIndex).valid := io.in(globalIndex).valid
      tile.io.in(localIndex).bits := io.in(globalIndex).bits
      io.in(globalIndex).ready := tile.io.in(localIndex).ready

      io.write(globalIndex).valid := tile.io.write(localIndex).valid
      io.write(globalIndex).bits := tile.io.write(localIndex).bits
      tile.io.write(localIndex).ready := io.write(globalIndex).ready

      io.result(globalIndex).valid := tile.io.result(localIndex).valid
      io.result(globalIndex).bits := tile.io.result(localIndex).bits
      tile.io.result(localIndex).ready := io.result(globalIndex).ready

      tile.io.abort(localIndex) := io.abort(globalIndex)
      io.busy(globalIndex) := tile.io.busy(localIndex)
    }
    coreOffset += tileCoreCounts(tileIndex)
  }
}
