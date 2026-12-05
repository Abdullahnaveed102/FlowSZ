package flowsz.experiments

import java.nio.charset.StandardCharsets
import java.nio.file.{Files, Paths}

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

final class BufferedInputControlSpec
    extends AnyFreeSpec
    with ChiselScalatestTester
    with Matchers {
  import FlowSZConstants._

  // Do not request output splitting here.  Debian's Verilator 5.020 package
  // enables a broken GCC PCH path when --output-split is present; the
  // monolithic build is deterministic and adequate for this local control.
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

  private final case class Run(
      totalCycles: Long,
      firstInputToDoneCycles: Long,
      inputCycles: Long,
      sourceStallCycles: Long,
      inputBackpressureCycles: Long,
      acceptedValues: Int,
      compressedBytes: Int,
      bytes: Vector[Byte],
      inputFireCycles: Vector[Long]
  )

  private def u32(value: Int): BigInt = BigInt(value & 0xffffffffL)
  private def f32(value: Float): Int = java.lang.Float.floatToRawIntBits(value)
  private var directReference: Option[Run] = None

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
          firstInputToDoneCycles =
            io.result.bits.firstInputToDoneCycles.peek().litValue.longValue,
          inputCycles = io.result.bits.inputCycles.peek().litValue.longValue,
          sourceStallCycles = io.result.bits.sourceStallCycles.peek().litValue.longValue,
          inputBackpressureCycles =
            io.result.bits.inputBackpressureCycles.peek().litValue.longValue,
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
    fail("matched control timed out")
  }

  "The matched triple-buffer replay control" - {
    "records the local-decision reference" in {
      test(new FlowSZCore(p)).withAnnotations(verilator) { dut =>
        initialize(dut.io, dut.clock, dut.reset)
        directReference = Some(runFrame(dut.io, dut.clock, comparisonValues))
      }
    }

    "preserves bytes and measures only the full-tile buffering boundary" in {
      val direct = directReference.getOrElse(fail("direct reference test did not run"))
      var replay: Run = null
      test(new BufferedInputControl(p)).withAnnotations(verilator) { dut =>
        initialize(dut.io, dut.clock, dut.reset)
        replay = runFrame(dut.io, dut.clock, comparisonValues)
      }

      replay.bytes shouldBe direct.bytes
      replay.compressedBytes shouldBe direct.compressedBytes
      replay.acceptedValues shouldBe comparisonValues.length
      replay.inputFireCycles.sliding(2).foreach {
        case Vector(a, b) => b - a shouldBe 1L
        case _ =>
      }
      StreamDecoder.fidelityViolations(
        comparisonValues,
        StreamDecoder.decode(replay.bytes).reconstructedBits,
        ebBits
      ) shouldBe empty

      val output = Paths.get("..", "evaluation", "generated", "buffering", "SIMULATION_RESULTS.tsv").toAbsolutePath.normalize
      val header = "architecture\tvalues\tinput_lanes\tcodec_bytes\ttotal_cycles\t" +
        "first_input_to_done_cycles\tinput_cycles\tsource_stall_cycles\t" +
        "input_backpressure_cycles\texternal_input_span_cycles\n"
      def row(name: String, run: Run): String = {
        val span = run.inputFireCycles.last - run.inputFireCycles.head + 1L
        s"$name\t${comparisonValues.length}\t${p.inputLanes}\t${run.compressedBytes}\t" +
          s"${run.totalCycles}\t${run.firstInputToDoneCycles}\t${run.inputCycles}\t" +
          s"${run.sourceStallCycles}\t${run.inputBackpressureCycles}\t$span\n"
      }
      Files.createDirectories(output.getParent)
      Files.write(
        output,
        (header + row("flow_local_decision", direct) +
          row("matched_triple_buffer_replay", replay)).getBytes(StandardCharsets.UTF_8)
      )
    }
  }
}
