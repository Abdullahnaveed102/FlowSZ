package flowsz.core.multicore

import chisel3._
import chiseltest._
import flowsz.core.{FlowSZConstants, FlowSZParams}
import org.scalatest.freespec.AnyFreeSpec
import org.scalatest.matchers.should.Matchers

import scala.collection.mutable

final class FlowSZCoreArraySpec
    extends AnyFreeSpec
    with ChiselScalatestTester
    with Matchers {
  private val errorBoundBits = java.lang.Float.floatToRawIntBits(0.5f)

  private def unsigned32(value: Int): BigInt = BigInt(value & 0xffffffffL)

  private def le32(value: Int): Vector[Byte] = Vector(
    value.toByte,
    (value >>> 8).toByte,
    (value >>> 16).toByte,
    (value >>> 24).toByte
  )

  private def expectedZeroFrame: Vector[Byte] =
    le32(FlowSZConstants.MagicWord.toInt) ++
      le32(FlowSZConstants.DescriptorWord.toInt) ++
      le32(1) ++ le32(errorBoundBits) ++ le32(1) ++
      le32(FlowSZConstants.FrameFeatureFlags) ++ Vector.fill(8)(0.toByte)

  private def initialize(dut: FlowSZCoreArray): Unit = {
    dut.clock.setTimeout(0)
    for (core <- 0 until dut.coreCount) {
      dut.io.cfg(core).valid.poke(false.B)
      dut.io.cfg(core).bits.n.poke(0.U)
      dut.io.cfg(core).bits.ebBits.poke(0.U)
      dut.io.cfg(core).bits.version.poke(0.U)
      dut.io.cfg(core).bits.outputCapacityBytes.poke(0.U)
      dut.io.in(core).valid.poke(false.B)
      dut.io.in(core).bits.values.foreach(_.poke(0.U))
      dut.io.in(core).bits.keep.poke(0.U)
      dut.io.in(core).bits.last.poke(false.B)
      dut.io.write(core).ready.poke(false.B)
      dut.io.result(core).ready.poke(false.B)
      dut.io.abort(core).poke(false.B)
    }
    dut.reset.poke(true.B)
    dut.clock.step(2)
    dut.reset.poke(false.B)
    dut.clock.step()
  }

  private def captureWrite(
      dut: FlowSZCoreArray,
      core: Int,
      memory: mutable.Map[Long, Byte]
  ): Unit = {
    if (
      dut.io.write(core).valid.peek().litToBoolean &&
      dut.io.write(core).ready.peek().litToBoolean
    ) {
      val address = dut.io.write(core).bits.address.peek().litValue.longValue
      val data = dut.io.write(core).bits.data.peek().litValue
      val keep = dut.io.write(core).bits.keep.peek().litValue
      for (byte <- 0 until dut.p.writerBytes if keep.testBit(byte)) {
        memory(address + byte) = ((data >> (byte * 8)) & 0xff).toByte
      }
    }
  }

  "The FlowSZ multicore array" - {
    "keeps output backpressure local to one independently configured core" in {
      val simulationParams = FlowSZParams(inputLanes = 4)
      test(new FlowSZCoreArray(2, simulationParams)) { dut =>
        initialize(dut)

        for (core <- 0 until 2) {
          dut.io.cfg(core).ready.expect(true.B)
          dut.io.cfg(core).bits.n.poke(1.U)
          dut.io.cfg(core).bits.ebBits.poke(unsigned32(errorBoundBits).U)
          dut.io.cfg(core).bits.version
            .poke(FlowSZConstants.FormatVersion.U)
          dut.io.cfg(core).bits.outputCapacityBytes.poke((1 << 20).U)
          dut.io.cfg(core).valid.poke(true.B)
        }
        dut.clock.step()
        for (core <- 0 until 2) {
          dut.io.cfg(core).valid.poke(false.B)
          dut.io.in(core).bits.values.foreach(_.poke(0.U))
          dut.io.in(core).bits.keep.poke(1.U)
          dut.io.in(core).bits.last.poke(true.B)
        }

        val pendingInput = Array(true, true)
        val memories = Array.fill(2)(mutable.Map.empty[Long, Byte])
        dut.io.write(0).ready.poke(false.B)
        dut.io.write(1).ready.poke(true.B)

        var cycle = 0
        var core1Done = false
        while (!core1Done && cycle < 200000) {
          for (core <- 0 until 2) {
            dut.io.in(core).valid.poke(pendingInput(core).B)
          }
          val inputFires = Array.tabulate(2) { core =>
            pendingInput(core) && dut.io.in(core).ready.peek().litToBoolean
          }
          captureWrite(dut, 0, memories(0))
          captureWrite(dut, 1, memories(1))

          if (dut.io.result(1).valid.peek().litToBoolean) {
            dut.io.result(1).bits.success.expect(true.B)
            dut.io.result(1).bits.compressedBytes.expect(
              expectedZeroFrame.length.U
            )
            core1Done = true
          } else {
            dut.clock.step()
            for (core <- 0 until 2 if inputFires(core)) {
              pendingInput(core) = false
            }
            cycle += 1
          }
        }
        core1Done shouldBe true
        pendingInput.toVector shouldBe Vector(false, false)
        dut.io.result(0).valid.expect(false.B)
        Vector.tabulate(expectedZeroFrame.length) { address =>
          memories(1).getOrElse(address.toLong, fail(s"missing core-1 byte $address"))
        } shouldBe expectedZeroFrame

        dut.io.result(1).ready.poke(true.B)
        dut.clock.step()
        dut.io.result(1).ready.poke(false.B)
        dut.io.write(0).ready.poke(true.B)

        var core0Done = false
        while (!core0Done && cycle < 400000) {
          captureWrite(dut, 0, memories(0))
          if (dut.io.result(0).valid.peek().litToBoolean) {
            dut.io.result(0).bits.success.expect(true.B)
            dut.io.result(0).bits.compressedBytes.expect(
              expectedZeroFrame.length.U
            )
            core0Done = true
          } else {
            dut.clock.step()
            cycle += 1
          }
        }
        core0Done shouldBe true
        Vector.tabulate(expectedZeroFrame.length) { address =>
          memories(0).getOrElse(address.toLong, fail(s"missing core-0 byte $address"))
        } shouldBe expectedZeroFrame

        dut.io.result(0).ready.poke(true.B)
        dut.clock.step()
      }
    }
  }
}
