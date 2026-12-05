package flowsz.experiments

import java.nio.charset.StandardCharsets
import java.nio.file.{Files, Paths}

import chisel3._
import chiseltest._
import chiseltest.simulator.VerilatorBackendAnnotation
import flowsz.core.ErrorCode
import flowsz.core.{FlowSZConstants, FlowSZCore}
import flowsz.testutil.StreamDecoder
import org.scalatest.freespec.AnyFreeSpec
import org.scalatest.matchers.should.Matchers

import scala.collection.mutable

/** Reviewer-response tests for transactional failure and same-core recovery.
  *
  * These tests exercise the production core; they do not modify it.
  */
final class FailureRecoverySpec
    extends AnyFreeSpec
    with ChiselScalatestTester
    with Matchers {
  import FlowSZConstants._

  private val annotations = Seq(VerilatorBackendAnnotation)
  private val normalBoundBits = java.lang.Float.floatToRawIntBits(0.5f)
  private val capacity = BigInt(1 << 20)

  private final case class Outcome(
      success: Boolean,
      error: Int,
      compressedBytes: Int,
      emittedBytes: Long,
      acceptedValues: Int,
      bytes: Vector[Byte],
      abortIssued: Boolean
  )

  private def u32(value: Int): BigInt = BigInt(value & 0xffffffffL)
  private def f32(value: Float): Int = java.lang.Float.floatToRawIntBits(value)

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
      values: IndexedSeq[Int],
      boundBits: Int = normalBoundBits,
      abortOnStalledWrite: Boolean = false
  ): Outcome = {
    while (!dut.io.cfg.ready.peek().litToBoolean) dut.clock.step()
    dut.io.cfg.bits.n.poke(values.length.U)
    dut.io.cfg.bits.ebBits.poke(u32(boundBits).U)
    dut.io.cfg.bits.version.poke(FormatVersion.U)
    dut.io.cfg.bits.outputCapacityBytes.poke(capacity.U)
    dut.io.cfg.valid.poke(true.B)
    dut.clock.step()
    dut.io.cfg.valid.poke(false.B)

    val memory = mutable.Map.empty[Long, Byte]
    var inputIndex = 0
    var held = false
    var heldCount = 0
    var abortIssued = false
    var releaseAfterAbort = false
    var cycle = 0L
    while (cycle < 100000L) {
      if (!held && inputIndex < values.length) {
        held = true
        heldCount = math.min(dut.p.inputLanes, values.length - inputIndex)
      }
      if (held) {
        for (lane <- 0 until dut.p.inputLanes) {
          val value = if (lane < heldCount) values(inputIndex + lane) else 0
          dut.io.in.bits.values(lane).poke(u32(value).U)
        }
        dut.io.in.bits.keep.poke(((BigInt(1) << heldCount) - 1).U)
        dut.io.in.bits.last.poke((inputIndex + heldCount == values.length).B)
        dut.io.in.valid.poke(true.B)
      } else {
        dut.io.in.valid.poke(false.B)
      }

      val holdOutput = abortOnStalledWrite && !abortIssued
      dut.io.write.ready.poke((!holdOutput || releaseAfterAbort).B)
      dut.io.abort.poke(false.B)
      dut.io.result.ready.poke(false.B)
      if (holdOutput && dut.io.write.valid.peek().litToBoolean) {
        dut.io.abort.poke(true.B)
        abortIssued = true
        releaseAfterAbort = true
      }

      val writeFire = dut.io.write.valid.peek().litToBoolean &&
        dut.io.write.ready.peek().litToBoolean
      if (writeFire) {
        val address = dut.io.write.bits.address.peek().litValue.longValue
        val data = dut.io.write.bits.data.peek().litValue
        val keep = dut.io.write.bits.keep.peek().litValue
        for (byte <- 0 until dut.p.writerBytes if keep.testBit(byte)) {
          memory(address + byte) = ((data >> (8 * byte)) & 0xff).toByte
        }
      }
      val inputFire = held && dut.io.in.ready.peek().litToBoolean

      if (dut.io.result.valid.peek().litToBoolean) {
        val success = dut.io.result.bits.success.peek().litToBoolean
        val error = dut.io.result.bits.error.peek().litValue.toInt
        val compressed = dut.io.result.bits.compressedBytes.peek().litValue.toInt
        val image = if (success) {
          Vector.tabulate(compressed) { address =>
            memory.getOrElse(address.toLong, fail(s"missing recovered byte $address"))
          }
        } else Vector.empty
        val outcome = Outcome(
          success = success,
          error = error,
          compressedBytes = compressed,
          emittedBytes = dut.io.result.bits.emittedBytes.peek().litValue.longValue,
          acceptedValues = dut.io.result.bits.acceptedValues.peek().litValue.toInt,
          bytes = image,
          abortIssued = abortIssued
        )
        dut.io.in.valid.poke(false.B)
        dut.io.abort.poke(false.B)
        dut.io.write.ready.poke(true.B)
        dut.io.result.ready.poke(true.B)
        dut.clock.step()
        dut.io.result.ready.poke(false.B)
        return outcome
      }

      dut.clock.step()
      if (inputFire) {
        inputIndex += heldCount
        held = false
      }
      cycle += 1L
    }
    fail("failure/recovery test timed out")
  }

  "The FlowSZ core fails transactionally and recovers without reset" in {
    test(new FlowSZCore).withAnnotations(annotations) { dut =>
      initialize(dut)
      val recoveryInput = Vector.tabulate(513)(index => f32((index * 1.25 - 91.0).toFloat))

      val invalidInput = Vector.fill(64)(f32(1.0f)).updated(37, 0x7fc00001)
      val invalid = runFrame(dut, invalidInput)
      invalid.success shouldBe false
      invalid.error shouldBe ErrorCode.InvalidInput
      invalid.compressedBytes shouldBe 0

      val afterInvalid = runFrame(dut, recoveryInput)
      afterInvalid.success shouldBe true
      StreamDecoder.fidelityViolations(
        recoveryInput,
        StreamDecoder.decode(afterInvalid.bytes).reconstructedBits,
        normalBoundBits
      ) shouldBe empty

      val tinyBoundBits = java.lang.Float.floatToRawIntBits(math.scalb(1.0f, -120))
      val overflow = runFrame(dut, Vector.fill(64)(f32(1.0f)), tinyBoundBits)
      overflow.success shouldBe false
      overflow.error shouldBe ErrorCode.QuantizerOverflow
      overflow.compressedBytes shouldBe 0

      val afterOverflow = runFrame(dut, recoveryInput)
      afterOverflow.success shouldBe true
      afterOverflow.bytes shouldBe afterInvalid.bytes

      val aborted = runFrame(
        dut,
        Vector.tabulate(1024)(index => f32(math.sin(index * 0.03).toFloat * 1000.0f)),
        abortOnStalledWrite = true
      )
      aborted.abortIssued shouldBe true
      aborted.success shouldBe false
      aborted.error shouldBe ErrorCode.Aborted
      aborted.compressedBytes shouldBe 0

      val afterAbort = runFrame(dut, recoveryInput)
      afterAbort.success shouldBe true
      afterAbort.bytes shouldBe afterInvalid.bytes

      val output = Paths.get("..", "evaluation", "generated", "failure_recovery", "RESULTS.tsv").toAbsolutePath.normalize
      val records = Seq(
        ("non_finite_mid_frame", invalid, afterInvalid),
        ("quantizer_overflow", overflow, afterOverflow),
        ("abort_while_write_stalled", aborted, afterAbort)
      )
      val header = "injected_failure\tfailure_error\tfailure_compressed_bytes\t" +
        "failure_emitted_scratch_bytes\trecovery_success\trecovery_error\t" +
        "recovery_compressed_bytes\trecovery_accepted_values\tbyte_identical_recovery\n"
      val rows = records.map { case (name, failure, recovery) =>
        s"$name\t${failure.error}\t${failure.compressedBytes}\t${failure.emittedBytes}\t" +
          s"${recovery.success}\t${recovery.error}\t${recovery.compressedBytes}\t" +
          s"${recovery.acceptedValues}\t${recovery.bytes == afterInvalid.bytes}\n"
      }.mkString
      Files.createDirectories(output.getParent)
      Files.write(output, (header + rows).getBytes(StandardCharsets.UTF_8))
    }
  }
}
