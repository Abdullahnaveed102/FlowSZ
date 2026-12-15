package flowsz.core

import chisel3._
import chiseltest._
import chiseltest.simulator.{VerilatorBackendAnnotation, VerilatorFlags}
import org.json4s.{JInt, JNull, JString}
import org.json4s.native.JsonMethods.parse
import org.scalatest.freespec.AnyFreeSpec
import org.scalatest.matchers.should.Matchers

import scala.io.Source
import scala.util.Using

private object FlowSZPowerOfTwoQuantizerSpec {
  final case class QuantizerCase(
      tag: Int,
      valueBits: BigInt,
      stepExponent: Int,
      expected: Option[BigInt]
  ) {
    val stepExponentOffset: Int = stepExponent + 149
  }
}

final class FlowSZPowerOfTwoQuantizerSpec
    extends AnyFreeSpec
    with ChiselScalatestTester
    with Matchers {
  import FlowSZPowerOfTwoQuantizerSpec.QuantizerCase

  private val verilator = Seq(
    VerilatorBackendAnnotation,
    VerilatorFlags(Seq("--output-split", "0"))
  )

  private lazy val vectors: Vector[QuantizerCase] = {
    val groups = Using.resource(Source.fromResource("flowsz/quantizer.json")) {
      source => parse(source.mkString).children
    }
    val cases = Vector.newBuilder[QuantizerCase]
    var tag = 0
    for (group <- groups) {
      (group \ "step_exponent") match {
        // The frame controller rejects invalid bounds before the lane runs.
        case JNull =>
        case JInt(exponent) =>
          for (sample <- (group \ "cases").children) {
            val bits = (sample \ "value_bits") match {
              case JString(hex) => BigInt(hex.stripPrefix("0x"), 16)
              case other => fail(s"invalid binary32 input bits: $other")
            }
            val expected = (sample \ "expected") match {
              case JInt(value) => Some(value)
              case JString("reject") => None
              case other => fail(s"invalid quantizer expectation: $other")
            }
            cases += QuantizerCase(tag, bits, exponent.toInt, expected)
            tag += 1
          }
        case other => fail(s"invalid step exponent: $other")
      }
    }
    require(tag > 0 && tag <= 512, "quantizer cases must fit in nine-bit tags")
    cases.result()
  }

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
      row: QuantizerCase
  ): Unit = {
    withClue(s"input 0x${row.valueBits.toString(16)}, step 2^${row.stepExponent}: ") {
      dut.io.out.bits.tag.expect(row.tag.U)
      dut.io.out.bits.invalid.expect((row.expected.isEmpty).B)
      row.expected.foreach(expected => dut.io.out.bits.q.expect(expected.S(32.W)))
    }
  }

  "The power-of-two quantizer" - {
    "matches the reference vectors at one request per cycle" in {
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
              dut.io.in.bits.tag.poke(row.tag.U)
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
      val selected = vectors.filter(row => row.tag % 5 == 0 || row.expected.isEmpty)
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
              dut.io.in.bits.tag.poke(row.tag.U)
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
