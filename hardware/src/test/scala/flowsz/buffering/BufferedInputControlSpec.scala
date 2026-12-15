package flowsz.buffering

import chisel3._
import chiseltest._
import chiseltest.simulator.VerilatorBackendAnnotation
import flowsz.core.{
  FlowSZConstants,
  FlowSZParams,
  FlowSZCore,
  FlowSZCoreIO
}
import flowsz.testutil.StreamDecoder
import org.scalatest.freespec.AnyFreeSpec
import org.scalatest.matchers.should.Matchers

import scala.collection.mutable
import scala.util.Random

private object BufferedInputControlSpec {
  final case class Run(
      totalCycles: Long,
      acceptedValues: Int,
      compressedBytes: Int,
      bytes: Vector[Byte],
      inputFireCycles: Vector[Long]
  )
}

final class BufferedInputControlSpec
    extends AnyFreeSpec
    with ChiselScalatestTester
    with Matchers {
  import BufferedInputControlSpec.Run
  import FlowSZConstants._

  private val verilator = Seq(VerilatorBackendAnnotation)
  private val p = FlowSZParams()
  private val ebBits = java.lang.Float.floatToRawIntBits(0.5f)
  private lazy val comparisonValues = {
    val random = new Random(0x5245504c41594cL)
    Vector.tabulate(32771) { index =>
      val value = math.sin(index * 0.013) * 120000.0 +
        math.cos(index * 0.00071) * 9000.0 + random.nextGaussian() * 5.0
      f32(value.toFloat)
    }
  }

  private def u32(value: Int): BigInt = BigInt(value & 0xffffffffL)
  private def f32(value: Float): Int = java.lang.Float.floatToRawIntBits(value)

  private def initialize(
      io: FlowSZCoreIO,
      clock: Clock,
      reset: Reset
  ): Unit = {
    clock.setTimeout(0)
    io.cfg.valid.poke(false.B)
    io.in.valid.poke(false.B)
    io.write.ready.poke(false.B)
    io.result.ready.poke(false.B)
    io.abort.poke(false.B)
    io.cfg.bits.n.poke(0.U)
    io.cfg.bits.ebBits.poke(0.U)
    io.cfg.bits.version.poke(0.U)
    io.cfg.bits.outputCapacityBytes.poke(0.U)
    io.in.bits.values.foreach(_.poke(0.U))
    io.in.bits.keep.poke(0.U)
    io.in.bits.last.poke(false.B)
    reset.poke(true.B)
    clock.step(2)
    reset.poke(false.B)
    clock.step()
  }

  private def runFrame(
      io: FlowSZCoreIO,
      clock: Clock,
      values: IndexedSeq[Int]
  ): Run = {
    while (!io.cfg.ready.peek().litToBoolean) clock.step()
    io.cfg.bits.n.poke(values.length.U)
    io.cfg.bits.ebBits.poke(u32(ebBits).U)
    io.cfg.bits.version.poke(FormatVersion.U)
    io.cfg.bits.outputCapacityBytes.poke((1 << 24).U)
    io.cfg.valid.poke(true.B)
    clock.step()
    io.cfg.valid.poke(false.B)

    val memory = mutable.Map.empty[Long, Byte]
    val fires = Vector.newBuilder[Long]
    var inputIndex = 0
    var held = false
    var heldCount = 0
    var cycle = 0L
    while (cycle < 1000000L) {
      if (!held && inputIndex < values.length) {
        held = true
        heldCount = math.min(p.inputLanes, values.length - inputIndex)
      }
      if (held) {
        for (lane <- 0 until p.inputLanes) {
          val value = if (lane < heldCount) values(inputIndex + lane) else 0
          io.in.bits.values(lane).poke(u32(value).U)
        }
        io.in.bits.keep.poke(((BigInt(1) << heldCount) - 1).U)
        io.in.bits.last.poke((inputIndex + heldCount == values.length).B)
        io.in.valid.poke(true.B)
      } else {
        io.in.valid.poke(false.B)
      }
      io.write.ready.poke(true.B)
      io.result.ready.poke(false.B)

      if (io.write.valid.peek().litToBoolean) {
        val address = io.write.bits.address.peek().litValue.longValue
        val data = io.write.bits.data.peek().litValue
        val keep = io.write.bits.keep.peek().litValue
        for (byte <- 0 until p.writerBytes if keep.testBit(byte)) {
          memory(address + byte) = ((data >> (8 * byte)) & 0xff).toByte
        }
      }
      val inputFire = held && io.in.ready.peek().litToBoolean
      if (inputFire) fires += cycle

      if (io.result.valid.peek().litToBoolean) {
        val success = io.result.bits.success.peek().litToBoolean
        val error = io.result.bits.error.peek().litValue.toInt
        withClue(s"frame failed with error=$error at cycle=$cycle: ") {
          success shouldBe true
        }
        val compressed = io.result.bits.compressedBytes.peek().litValue.toInt
        val bytes = Vector.tabulate(compressed) { address =>
          memory.getOrElse(address.toLong, fail(s"missing output byte $address"))
        }
        val result = Run(
          totalCycles = io.result.bits.totalCycles.peek().litValue.longValue,
          acceptedValues = io.result.bits.acceptedValues.peek().litValue.toInt,
          compressedBytes = compressed,
          bytes = bytes,
          inputFireCycles = fires.result()
        )
        io.in.valid.poke(false.B)
        io.result.ready.poke(true.B)
        clock.step()
        io.result.ready.poke(false.B)
        return result
      }

      clock.step()
      if (inputFire) {
        inputIndex += heldCount
        held = false
      }
      cycle += 1L
    }
    fail("frame compression timed out")
  }

  private def checkInputRate(run: Run): Unit = {
    run.acceptedValues shouldBe comparisonValues.length
    run.inputFireCycles.sliding(2).foreach {
      case Vector(a, b) => b - a shouldBe 1L
      case _ =>
    }
  }

  "Capturing a tile before compression" - {
    "preserves the encoded bytes and adds one tile of startup latency" in {
      var reference = Option.empty[Run]
      test(new FlowSZCore(p)).withAnnotations(verilator) { dut =>
        initialize(dut.io, dut.clock, dut.reset)
        reference = Some(runFrame(dut.io, dut.clock, comparisonValues))
      }
      val direct = reference.getOrElse(fail("no output from the streaming core"))
      checkInputRate(direct)

      test(new BufferedInputControl(p)).withAnnotations(verilator) { dut =>
        initialize(dut.io, dut.clock, dut.reset)
        val replay = runFrame(dut.io, dut.clock, comparisonValues)
        checkInputRate(replay)
        replay.totalCycles - direct.totalCycles shouldBe p.rowsPerTile.toLong
        replay.bytes shouldBe direct.bytes
        replay.compressedBytes shouldBe direct.compressedBytes
        StreamDecoder.fidelityViolations(
          comparisonValues,
          StreamDecoder.decode(replay.bytes).reconstructedBits,
          ebBits
        ) shouldBe empty
      }
    }
  }
}
