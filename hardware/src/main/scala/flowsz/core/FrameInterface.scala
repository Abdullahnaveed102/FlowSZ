package flowsz.core

import chisel3._

object ErrorCode {
  final val Width = 4
  final val None = 0
  final val UnsupportedVersion = 1
  final val ZeroLength = 2
  final val InvalidErrorBound = 3
  final val InsufficientCapacity = 4
  final val InvalidInput = 5
  final val QuantizerOverflow = 6
  final val ArithmeticFailure = 7
  final val SelectedIntMin = 8
  final val InputLengthMismatch = 9
  final val PayloadTooLarge = 10
  final val Aborted = 11
  final val FrameTooLarge = 12
}

/** Configuration for one frame. The bound uses the raw bits of a binary32 value. */
class FrameConfig extends Bundle {
  val n = UInt(32.W)
  val ebBits = UInt(32.W)
  val version = UInt(8.W)
  val outputCapacityBytes = UInt(64.W)
}

/** Frame status and cycle counts. Only successful frames have a usable payload.
  * The finalizer counter measures block analysis. The replay and bank stall
  * counters remain zero because the core processes each input beat once.
  */
class FrameResult extends Bundle {
  val success = Bool()
  val error = UInt(ErrorCode.Width.W)
  val compressedBytes = UInt(64.W)
  val totalCycles = UInt(64.W)
  val firstInputToDoneCycles = UInt(64.W)

  val inputCycles = UInt(64.W)
  val sourceStallCycles = UInt(64.W)
  val inputBackpressureCycles = UInt(64.W)
  val paddingCycles = UInt(64.W)
  val finalizerBusyCycles = UInt(64.W)
  val replayBusyCycles = UInt(64.W)
  val packerBusyCycles = UInt(64.W)
  val outputCycles = UInt(64.W)
  val outputStallCycles = UInt(64.W)
  val tileBankStallCycles = UInt(64.W)
  val groupBankStallCycles = UInt(64.W)

  val acceptedValues = UInt(32.W)
  val launchedTiles = UInt(25.W)
  val emittedBeats = UInt(64.W)
  val emittedBytes = UInt(64.W)
}
