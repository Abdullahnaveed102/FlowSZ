package flowsz.core

import chisel3._
import chiseltest._
import chiseltest.simulator.{VerilatorBackendAnnotation, VerilatorFlags}
import org.scalatest.freespec.AnyFreeSpec
import org.scalatest.matchers.should.Matchers

import java.nio.file.{Files, Path, Paths}
import scala.jdk.CollectionConverters._

final class FlowSZPowerOfTwoQuantizerSpec
    extends AnyFreeSpec
    with ChiselScalatestTester
    with Matchers {

  private final case class VectorRow(
      index: Int,
      name: String,
      valueBits: BigInt,
      stepExponent: Int,
      accepted: Boolean,
      q: Option[BigInt]
  ) {
    val stepExponentOffset: Int = stepExponent + 149
  }

  private val verilator = Seq(
    VerilatorBackendAnnotation,
    VerilatorFlags(Seq("--output-split", "0"))
  )

  private def unsignedHex(text: String): BigInt =
    BigInt(text.stripPrefix("0x"), 16)

  private def vectorPath: Path = Paths.get("src", "test", "resources", "flowsz", "quantizer.csv")

  private lazy val vectors: Vector[VectorRow] =
    Files
      .readAllLines(vectorPath)
      .asScala
      .drop(1)
      .map(_.split(",", -1).toVector)
      // Invalid-bound rows have no effective/step exponent and are checked at
      // the frame-controller boundary instead of the quantizer-lane boundary.
      .filter(fields => fields(7).nonEmpty)
      .map { fields =>
        val accepted = fields(8) == "accept"
        VectorRow(
          index = fields(0).toInt,
          name = fields(1),
          valueBits = unsignedHex(fields(3)),
          stepExponent = fields(7).toInt,
          accepted = accepted,
          q = if (accepted) Some(BigInt(fields(9))) else None
        )
      }
      .toVector

  private def initialize(
      dut: FlowSZPowerOfTwoQuantizerPipeline
  ): Unit = {
    dut.io.in.valid.poke(false.B)
    dut.io.in.bits.value.poke(0.U)
    dut.io.in.bits.stepExponentOffset.poke(149.U)
    dut.io.in.bits.tag.poke(0.U)
    dut.io.out.ready.poke(false.B)
    dut.reset.poke(true.B)
    dut.clock.step(2)
    dut.reset.poke(false.B)
  }

  private def expectOutput(
      dut: FlowSZPowerOfTwoQuantizerPipeline,
      row: VectorRow
  ): Unit = {
    withClue(s"vector ${row.index} ${row.name}: ") {
      dut.io.out.bits.tag.expect(row.index.U)
      dut.io.out.bits.invalid.expect((!row.accepted).B)
      row.q.foreach(expected => dut.io.out.bits.q.expect(expected.S(32.W)))
    }
  }

  "The clean-nearest power-of-two quantizer" - {
    "matches every applicable finalized directed vector at one request per cycle" in {
      test(new FlowSZPowerOfTwoQuantizerPipeline(tagWidth = 9))
        .withAnnotations(verilator) { dut =>
          dut.clock.setTimeout(0)
          initialize(dut)
          dut.io.out.ready.poke(true.B)

          var offered = 0
          var retired = 0
          var cycle = 0L
          val inputFireCycles = Vector.newBuilder[Long]

          while (retired < vectors.length && cycle < 2000L) {
            if (offered < vectors.length) {
              val row = vectors(offered)
              dut.io.in.valid.poke(true.B)
              dut.io.in.bits.value.poke(row.valueBits.U)
              dut.io.in.bits.stepExponentOffset
                .poke(row.stepExponentOffset.U)
              dut.io.in.bits.tag.poke(row.index.U)
            } else {
              dut.io.in.valid.poke(false.B)
            }

            val inputFire = offered < vectors.length &&
              dut.io.in.ready.peek().litToBoolean
            if (inputFire) inputFireCycles += cycle

            if (dut.io.out.valid.peek().litToBoolean) {
              expectOutput(dut, vectors(retired))
              retired += 1
            }

            dut.clock.step()
            if (inputFire) offered += 1
            cycle += 1L
          }

          retired shouldBe vectors.length
          val fires = inputFireCycles.result()
          fires should have size vectors.length
          fires.sliding(2).foreach(pair => pair(1) - pair(0) shouldBe 1L)
        }
    }

    "holds results stable through backpressure without loss or reordering" in {
      val selected = vectors.filter(row => row.index % 5 == 0 || !row.accepted)
      test(new FlowSZPowerOfTwoQuantizerPipeline(tagWidth = 9))
        .withAnnotations(verilator) { dut =>
          dut.clock.setTimeout(0)
          initialize(dut)

          var offered = 0
          var retired = 0
          var cycle = 0L
          var stalled: Option[(BigInt, Boolean, BigInt)] = None

          while (retired < selected.length && cycle < 3000L) {
            val ready = cycle % 11L < 4L || cycle > 500L
            dut.io.out.ready.poke(ready.B)

            if (offered < selected.length) {
              val row = selected(offered)
              dut.io.in.valid.poke(true.B)
              dut.io.in.bits.value.poke(row.valueBits.U)
              dut.io.in.bits.stepExponentOffset
                .poke(row.stepExponentOffset.U)
              dut.io.in.bits.tag.poke(row.index.U)
            } else {
              dut.io.in.valid.poke(false.B)
            }

            val inputFire = offered < selected.length &&
              dut.io.in.ready.peek().litToBoolean
            val outputValid = dut.io.out.valid.peek().litToBoolean
            val current = if (outputValid) {
              Some(
                (
                  dut.io.out.bits.q.peek().litValue,
                  dut.io.out.bits.invalid.peek().litToBoolean,
                  dut.io.out.bits.tag.peek().litValue
                )
              )
            } else None

            stalled.foreach(previous => current shouldBe Some(previous))
            if (outputValid && ready) {
              expectOutput(dut, selected(retired))
              retired += 1
              stalled = None
            } else if (outputValid) {
              stalled = current
            } else {
              stalled = None
            }

            dut.clock.step()
            if (inputFire) offered += 1
            cycle += 1L
          }

          retired shouldBe selected.length
        }
    }
  }
}
