package flowsz.core.multicore

import org.scalatest.freespec.AnyFreeSpec
import org.scalatest.matchers.should.Matchers

final class FlowSZMulticorePlanSpec
    extends AnyFreeSpec
    with Matchers {
  "The multicore tiling plan" - {
    "covers every core exactly once for all supported array sizes" in {
      for (coreCount <- FlowSZMulticorePlan.SupportedCoreCounts) {
        val tileCount = FlowSZMulticorePlan.tileCount(coreCount)
        tileCount shouldBe ((coreCount + 3) / 4)
        val tileSizes = (0 until tileCount).map { tileIndex =>
          FlowSZMulticorePlan.coresInTile(coreCount, tileIndex)
        }
        tileSizes.forall(size => size >= 1 && size <= 4) shouldBe true
        tileSizes.sum shouldBe coreCount
        val indices = tileSizes.zipWithIndex.flatMap {
          case (size, tileIndex) =>
            (0 until size).map(localIndex => tileIndex * 4 + localIndex)
        }
        indices shouldBe (0 until coreCount)
      }
    }

    "rejects unsupported core counts" in {
      for (coreCount <- Seq(0, 1, 3, 5, 128)) {
        an[IllegalArgumentException] should be thrownBy {
          FlowSZMulticorePlan.validateCoreCount(coreCount)
        }
      }
    }
  }
}
