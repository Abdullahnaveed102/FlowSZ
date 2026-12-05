package flowsz.core

import chisel3._
import chisel3.util.{Decoupled, log2Ceil}
import flowsz.core.FrameConfig
import flowsz.core.FrameResult

/** Width choices for one single-pass FlowSZ compressor core. */
final case class FlowSZParams(
    inputLanes: Int = 16,
    writerWords: Int = 32,
    recordQueueDepth: Int = 2,
    headerQueueDepth: Int = 2
) {
  require(inputLanes >= 4 && (inputLanes & (inputLanes - 1)) == 0)
  require(inputLanes <= 16, "FlowSZ block-local buffering supports up to 16 lanes")
  require(FlowSZConstants.BlockValues % inputLanes == 0)
  require(FlowSZConstants.TileValues % inputLanes == 0)
  require(writerWords >= FlowSZConstants.MaxRecordWords)
  require((writerWords & (writerWords - 1)) == 0)
  require(recordQueueDepth >= 2)
  require(headerQueueDepth >= 2)

  val rowsPerBlock: Int = FlowSZConstants.BlockValues / inputLanes
  val rowsPerTile: Int = FlowSZConstants.TileValues / inputLanes
  val rowBits: Int = math.max(1, log2Ceil(rowsPerTile))
  val inputKeepBits: Int = inputLanes
  val writerBits: Int = writerWords * 32
  val writerBytes: Int = writerWords * 4
}

object FlowSZConstants {
  final val FormatVersion = 2
  final val MagicWord: Long = 0x325a5346L
  final val DescriptorWord: Long = 0x05080102L
  final val FinalFeatureFlags = 0x19

  final val BlockValues = 32
  final val BlocksPerTile = 8
  final val TileValues = BlockValues * BlocksPerTile
  final val MaxRecordWords = 32
  final val GlobalHeaderWords = 6
  final val GlobalHeaderBytes = 24
  final val TileHeaderWords = 2
  final val AnchorWords = 1
  final val MaxFrameElements = 1057222656L

  final val AnchorFlag = 0x40
  final val Lz2Flag = 0x80
}

class FlowSZInputBeat(val p: FlowSZParams) extends Bundle {
  val values = Vec(p.inputLanes, UInt(32.W))
  val keep = UInt(p.inputKeepBits.W)
  val last = Bool()
}

class FlowSZMemoryWrite(val p: FlowSZParams) extends Bundle {
  val address = UInt(64.W)
  val data = UInt(p.writerBits.W)
  val keep = UInt(p.writerBytes.W)
}

class FlowSZCoreIO(val p: FlowSZParams) extends Bundle {
  val cfg = Flipped(Decoupled(new FrameConfig))
  val in = Flipped(Decoupled(new FlowSZInputBeat(p)))
  val write = Decoupled(new FlowSZMemoryWrite(p))
  val result = Decoupled(new FrameResult)
  val abort = Input(Bool())
  val busy = Output(Bool())
}

class FlowSZAnalysisBeat(val p: FlowSZParams) extends Bundle {
  val values = Vec(p.inputLanes, UInt(32.W))
  val realMask = UInt(p.inputLanes.W)
  val row = UInt(p.rowBits.W)
  val tile = UInt(25.W)
  val lastFrameTile = Bool()
  val nonFinite = Bool()
}

/** One selected block awaiting plane formation. */
class FlowSZSelectedBlock extends Bundle {
  val residuals = Vec(FlowSZConstants.BlockValues, UInt(32.W))
  val rate = UInt(5.W)
  val address = UInt(64.W)
}

/** An absolute-address write expressed as little-endian 32-bit words. */
class FlowSZWriteChunk(val p: FlowSZParams) extends Bundle {
  val address = UInt(64.W)
  // Exclusive byte address after the final valid word.  Producers already
  // know their encoded length, so carrying the end address avoids rebuilding
  // it from the wide keep mask on the writer's payload-enable path.
  val endAddress = UInt(64.W)
  val data = Vec(p.writerWords, UInt(32.W))
  val keepWords = UInt(p.writerWords.W)
}

/** Compact queue form of a tile-header backpatch. */
class FlowSZTileHeaderWrite extends Bundle {
  val address = UInt(64.W)
  val endAddress = UInt(64.W)
  val descriptors = UInt(64.W)
  val anchor = UInt(32.W)
  val anchored = Bool()
}

class FlowSZFrameStart extends Bundle {
  val n = UInt(32.W)
  val ebBits = UInt(32.W)
  val numTiles = UInt(25.W)
  val outputCapacityBytes = UInt(64.W)
}

class FlowSZFrameDone extends Bundle {
  val compressedBytes = UInt(64.W)
  val tiles = UInt(25.W)
}
