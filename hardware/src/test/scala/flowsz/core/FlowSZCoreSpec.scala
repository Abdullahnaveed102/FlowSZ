package flowsz.core

import java.io.InputStream
import java.nio.{ByteBuffer, ByteOrder}
import java.util.Base64

import chisel3._
import chiseltest._
import chiseltest.simulator.{VerilatorBackendAnnotation, VerilatorFlags}
import flowsz.core.ErrorCode
import flowsz.testutil.{StreamDecoder, TestBytes}
import org.scalatest.freespec.AnyFreeSpec
import org.scalatest.matchers.should.Matchers

import scala.collection.mutable
import scala.util.Random
import scala.util.Using

final class FlowSZCoreSpec
    extends AnyFreeSpec
    with ChiselScalatestTester
    with Matchers {
  import FlowSZConstants._

  private val verilator = Seq(
    VerilatorBackendAnnotation,
    VerilatorFlags(Seq("--output-split", "0"))
  )
  private val ebBits = java.lang.Float.floatToRawIntBits(0.5f)
  private val capacity = BigInt(1 << 22)
  private val sampleResourceRoot = "flowsz"
  private val sampleInput = "sample.input.f32"
  private val sampleErrorBoundBits = 0x3e000000
  private val sampleInputPrefixSha256 = "8554a30e9844f95a7989d1953e5bccfbd8c31b964f0226ea8851d4f4b1a577dd"
  private val sampleExpectedSha256 = "60130fa5c26337078e3e70c68c3725afa2548ffcdf5c92f6fccca888210b9fe9"
  private val sampleExpectedBase64 = "RlNaMgIBCAUAAgAAAAAAPgIAAAAZAAAAwQUFBQUFBYGWDwAAArWQAcP/0AMEAAAAA9ABdAQv/oAAAAAAAAAAAAQAAAAv/oAAL/6F0AAgAC8AAAAAAAAAAAAgAAAAARf/AXsX//6BAAAAAAAAAAAAAAABAAAgAAgAKqgEugBX80AAAAAAAAAAAAAACAAb/0BAG/9FkgAAAG0AAAAAAAAAAAAAAEAAACv+In0r/P2AAAAAAAACAAAAAAAAAAKiARJV9wmzd0UFBQUFBYEFsw8AABf+wAAX/sLpEAAAFgAAAAAAAAAAEAAAAACAJ/8iqqf//VAAAAAAAAAAAAAAAIAAAEAEAABBbABdABP/oAAAAAAAAAAAAAQAAAv/YAAL/2F0AAAgCwAAAAAAAAAAAAAgAAAAC/8AXov//6ABAAAAAAAAAAAAAAABAMgAAAjKqgBeABX/oAAAAAAAAAAAAAAACESAEILFgDnHQAAK/0ifSv+/YAAAAAAAAAAAAABAAAAA"

  private final case class Run(
      success: Boolean,
      error: Int,
      compressedBytes: Int,
      emittedBytes: Int,
      acceptedValues: Int,
      launchedTiles: Int,
      inputBackpressureCycles: Long,
      outputStallCycles: Long,
      bytes: Vector[Byte],
      inputFireCycles: Vector[Long]
  )

  private def unsigned32(value: Int): BigInt = BigInt(value & 0xffffffffL)
  private def f32(value: Float): Int = java.lang.Float.floatToRawIntBits(value)
  private def le32(value: Int): Vector[Byte] = Vector(
    value.toByte,
    (value >>> 8).toByte,
    (value >>> 16).toByte,
    (value >>> 24).toByte
  )

  private def resourceBytes(name: String): Array[Byte] = {
    val loader = Thread.currentThread().getContextClassLoader
    val stream: InputStream = Option(
      loader.getResourceAsStream(s"$sampleResourceRoot/$name")
    ).getOrElse {
      throw new IllegalArgumentException(s"missing sample test resource: $name")
    }
    Using.resource(stream)(_.readAllBytes())
  }

  private def littleEndianWords(bytes: Array[Byte]): Vector[Int] = {
    require(bytes.length % 4 == 0)
    val buffer = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
    Vector.fill(bytes.length / 4)(buffer.getInt())
  }

  private def initialize(dut: FlowSZCore): Unit = {
    dut.clock.setTimeout(0)
    dut.io.cfg.valid.poke(false.B)
    dut.io.in.valid.poke(false.B)
    dut.io.write.ready.poke(false.B)
    dut.io.result.ready.poke(false.B)
    dut.io.abort.poke(false.B)
    dut.io.cfg.bits.n.poke(0.U)
    dut.io.cfg.bits.ebBits.poke(0.U)
    dut.io.cfg.bits.version.poke(0.U)
    dut.io.cfg.bits.outputCapacityBytes.poke(0.U)
    dut.io.in.bits.values.foreach(_.poke(0.U))
    dut.io.in.bits.keep.poke(0.U)
    dut.io.in.bits.last.poke(false.B)
    dut.reset.poke(true.B)
    dut.clock.step(2)
    dut.reset.poke(false.B)
    dut.clock.step()
  }

  private def runFrame(
      dut: FlowSZCore,
      n: Int,
      values: IndexedSeq[Int],
      version: Int = FormatVersion,
      boundBits: Int = ebBits,
      outputCapacity: BigInt = capacity,
      outputReady: Long => Boolean = _ => true,
      firstKeepOverride: Option[Int] = None,
      maxCycles: Long = 200000L
  ): Run = {
    while (!dut.io.cfg.ready.peek().litToBoolean) { dut.clock.step() }
    dut.io.cfg.bits.n.poke(unsigned32(n).U)
    dut.io.cfg.bits.ebBits.poke(unsigned32(boundBits).U)
    dut.io.cfg.bits.version.poke(version.U)
    dut.io.cfg.bits.outputCapacityBytes.poke(outputCapacity.U)
    dut.io.cfg.valid.poke(true.B)
    dut.clock.step()
    dut.io.cfg.valid.poke(false.B)

    val memory = mutable.Map.empty[Long, Byte]
    val inputFires = Vector.newBuilder[Long]
    var inputIndex = 0
    var beatIndex = 0
    var cycle = 0L
    var held = false
    var heldCount = 0
    var observedOutputStalls = 0L
    var stalledWrite: Option[(Long, BigInt, BigInt)] = None

    while (cycle < maxCycles) {
      if (!held && inputIndex < values.length) {
        heldCount = math.min(dut.p.inputLanes, values.length - inputIndex)
        held = true
      }
      if (held) {
        for (lane <- 0 until dut.p.inputLanes) {
          val value = if (lane < heldCount) values(inputIndex + lane) else 0
          dut.io.in.bits.values(lane).poke(unsigned32(value).U)
        }
        val naturalKeep = (1 << heldCount) - 1
        val keep = if (beatIndex == 0) firstKeepOverride.getOrElse(naturalKeep)
        else naturalKeep
        dut.io.in.bits.keep.poke(keep.U)
        dut.io.in.bits.last.poke((inputIndex + heldCount >= n).B)
        dut.io.in.valid.poke(true.B)
      } else {
        dut.io.in.valid.poke(false.B)
      }

      val ready = outputReady(cycle)
      dut.io.write.ready.poke(ready.B)
      dut.io.result.ready.poke(false.B)
      val writeValid = dut.io.write.valid.peek().litToBoolean
      val write = if (writeValid) {
        Some(
          (
            dut.io.write.bits.address.peek().litValue.longValue,
            dut.io.write.bits.data.peek().litValue,
            dut.io.write.bits.keep.peek().litValue
          )
        )
      } else None
      stalledWrite.foreach(previous => write shouldBe Some(previous))
      if (writeValid && !ready) {
        observedOutputStalls += 1L
        stalledWrite = write
      } else {
        stalledWrite = None
      }
      if (writeValid && ready) {
        val (address, data, keep) = write.get
        keep should not be BigInt(0)
        (keep & (keep + 1)) shouldBe BigInt(0)
        for (byte <- 0 until dut.p.writerBytes if keep.testBit(byte)) {
          memory(address + byte) = ((data >> (8 * byte)) & 0xff).toByte
        }
      }

      val inputFire = held && dut.io.in.ready.peek().litToBoolean
      if (inputFire) { inputFires += cycle }

      if (dut.io.result.valid.peek().litToBoolean) {
        val success = dut.io.result.bits.success.peek().litToBoolean
        val error = dut.io.result.bits.error.peek().litValue.toInt
        val compressed = dut.io.result.bits.compressedBytes.peek().litValue.toInt
        val emitted = dut.io.result.bits.emittedBytes.peek().litValue.toInt
        val accepted = dut.io.result.bits.acceptedValues.peek().litValue.toInt
        val tiles = dut.io.result.bits.launchedTiles.peek().litValue.toInt
        val inputBp = dut.io.result.bits.inputBackpressureCycles.peek().litValue.longValue
        val outputStalls = dut.io.result.bits.outputStallCycles.peek().litValue.longValue
        outputStalls shouldBe observedOutputStalls
        val image = if (success) {
          Vector.tabulate(compressed) { address =>
            memory.getOrElse(address.toLong, fail(s"missing FlowSZ byte $address"))
          }
        } else Vector.empty
        dut.io.in.valid.poke(false.B)
        dut.io.write.ready.poke(true.B)
        dut.io.result.ready.poke(true.B)
        dut.clock.step()
        dut.io.result.ready.poke(false.B)
        return Run(
          success,
          error,
          compressed,
          emitted,
          accepted,
          tiles,
          inputBp,
          outputStalls,
          image,
          inputFires.result()
        )
      }

      dut.clock.step()
      if (inputFire) {
        inputIndex += heldCount
        beatIndex += 1
        held = false
      }
      cycle += 1L
    }
    fail(s"FlowSZ timed out after $maxCycles cycles")
  }

  "The single-pass FlowSZ core" - {
    "emits exact FSZ2 bytes for zero and anchored-constant tiles" in {
      test(new FlowSZCore).withAnnotations(verilator) { dut =>
        initialize(dut)
        val zero = runFrame(dut, 1, Vector(f32(0.0f)))
        zero.success shouldBe true
        zero.error shouldBe ErrorCode.None
        zero.bytes shouldBe (
          le32(MagicWord.toInt) ++ le32(DescriptorWord.toInt) ++ le32(1) ++
            le32(ebBits) ++ le32(1) ++ le32(FinalFeatureFlags) ++
            Vector.fill(8)(0.toByte)
        )
        zero.emittedBytes shouldBe zero.compressedBytes

        val q = 1000
        val constant = runFrame(dut, TileValues, Vector.fill(TileValues)(f32(q.toFloat)))
        constant.success shouldBe true
        constant.bytes shouldBe (
          le32(MagicWord.toInt) ++ le32(DescriptorWord.toInt) ++
            le32(TileValues) ++ le32(ebBits) ++ le32(1) ++
            le32(FinalFeatureFlags) ++ Vector(AnchorFlag.toByte) ++
            Vector.fill(7)(0.toByte) ++ le32(q)
        )
        constant.acceptedValues shouldBe TileValues
        constant.launchedTiles shouldBe 1
      }
    }

    "matches the independent Python FSZ2 golden on a deterministic synthetic field" in {
      val nValues = 512
      val inputBytes = resourceBytes(sampleInput).take(nValues * 4)
      val inputBits = littleEndianWords(inputBytes)
      val expected = Base64.getDecoder.decode(sampleExpectedBase64).toVector

      TestBytes.sha256(inputBytes) shouldBe sampleInputPrefixSha256
      expected should have length 384
      TestBytes.sha256(expected.toArray) shouldBe sampleExpectedSha256

      test(new FlowSZCore).withAnnotations(verilator) { dut =>
        initialize(dut)
        val run = runFrame(
          dut,
          nValues,
          inputBits,
          boundBits = sampleErrorBoundBits,
          outputCapacity = expected.length
        )
        run.success shouldBe true
        run.error shouldBe ErrorCode.None
        run.bytes shouldBe expected
        run.compressedBytes shouldBe expected.length
        run.emittedBytes shouldBe expected.length
        run.acceptedValues shouldBe nValues
        run.launchedTiles shouldBe 2
        run.inputFireCycles.sliding(2).foreach {
          case Vector(a, b) => b - a shouldBe 1L
          case _ =>
        }
        run.inputBackpressureCycles shouldBe 0L
        val decoded = StreamDecoder.decode(run.bytes)
        StreamDecoder.fidelityViolations(
          inputBits,
          decoded.reconstructedBits,
          sampleErrorBoundBits
        ) shouldBe empty
      }
    }

    "preserves strict error bounds and a full-rate 16-value/cycle input stream" in {
      test(new FlowSZCore).withAnnotations(verilator) { dut =>
        initialize(dut)
        val random = new Random(0x46535a33L)
        val input = Vector.tabulate(4099) { index =>
          val value = math.sin(index * 0.019) * 100000.0 + random.nextGaussian() * 7.0
          f32(value.toFloat)
        }
        val run = runFrame(dut, input.length, input)
        run.success shouldBe true
        run.error shouldBe ErrorCode.None
        run.inputFireCycles.sliding(2).foreach {
          case Vector(a, b) => b - a shouldBe 1L
          case _ =>
        }
        run.inputBackpressureCycles shouldBe 0L
        run.emittedBytes shouldBe run.compressedBytes
        val decoded = StreamDecoder.decode(run.bytes)
        decoded.header.nElements shouldBe input.length
        StreamDecoder.fidelityViolations(
          input,
          decoded.reconstructedBits,
          ebBits
        ) shouldBe empty
      }
    }

    "holds wide writes stable under backpressure and reports capacity failure" in {
      test(new FlowSZCore).withAnnotations(verilator) { dut =>
        initialize(dut)
        val input = Vector.tabulate(777)(index => f32((index * index - 20000).toFloat))
        val stalled = runFrame(
          dut,
          input.length,
          input,
          outputReady = cycle => cycle % 5 != 2 && cycle % 7 != 3
        )
        stalled.success shouldBe true
        stalled.outputStallCycles should be > 0L
        StreamDecoder.decode(stalled.bytes).header.nElements shouldBe input.length

        val failed = runFrame(
          dut,
          input.length,
          input,
          outputCapacity = GlobalHeaderBytes.U.litValue
        )
        failed.success shouldBe false
        failed.error shouldBe ErrorCode.InsufficientCapacity
        failed.compressedBytes shouldBe 0
      }
    }

    "rejects malformed input and unsupported configuration transactionally" in {
      test(new FlowSZCore).withAnnotations(verilator) { dut =>
        initialize(dut)
        val badVersion = runFrame(dut, 1, Vector(f32(1.0f)), version = 99)
        badVersion.success shouldBe false
        badVersion.error shouldBe ErrorCode.UnsupportedVersion

        val badKeep = runFrame(
          dut,
          17,
          Vector.fill(17)(f32(1.0f)),
          firstKeepOverride = Some(0x7fff)
        )
        badKeep.success shouldBe false
        badKeep.error shouldBe ErrorCode.InputLengthMismatch
      }
    }
  }
}
