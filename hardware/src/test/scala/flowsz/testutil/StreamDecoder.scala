package flowsz.testutil

/** Independent, test-only parser and decoder for the final FlowSZ stream.
  *
  * This code deliberately has no dependency on the production FlowSZ
  * implementation or on the Python reference model.  It is the scoreboard
  * used to check addressed output writes after they have been materialized
  * into a contiguous byte stream.
  *
  * FlowSZ has a 24-byte little-endian frame header followed by tile-major records.
  * Each 256-value tile starts with eight rate/mode bytes, may carry a signed
  * integer anchor, and then carries its eight sign/bit-plane records in block
  * order.  Predictor and anchor arithmetic is modulo 2^32.  The production
  * hardware emits only strictly certified power-of-two streams and rejects an
  * unsupported q/reconstruction domain transactionally; it never emits the
  * reserved raw-tile mode.
  */
object StreamDecoder {
  final val Magic = 0x325a5346
  final val Descriptor = 0x05080102
  final val FormatVersion = 2
  final val Float32Datatype = 1
  final val TileValues = 256
  final val BlockValues = 32
  final val BlocksPerTile = 8
  final val GlobalHeaderBytes = 24
  final val TileHeaderBytes = 8
  final val PerBlockModeFlag = 1
  final val PowerOfTwoQuantizerFlag = 1 << 3
  final val StrictBoundFlag = 1 << 4
  final val FinalFlags =
    PerBlockModeFlag | PowerOfTwoQuantizerFlag | StrictBoundFlag

  private final val RateMask = 0x1f
  private final val RawFlag = 0x20
  private final val AnchorFlag = 0x40
  private final val Lz2Flag = 0x80
  private final val FollowingReservedMask = AnchorFlag | RawFlag

  final case class GlobalHeader(
      nElements: Int,
      errorBoundBits: Int,
      numTiles: Int,
      flags: Int
  )

  final case class BlockHeader(order: Int, rate: Int) {
    require(order == 1 || order == 2)
    require(rate >= 0 && rate <= 31)
  }

  final case class TileHeader(
      anchored: Boolean,
      rawTile: Boolean,
      blocks: Vector[BlockHeader]
  ) {
    require(blocks.length == BlocksPerTile)
  }

  final case class DecodedTile(
      index: Int,
      header: TileHeader,
      anchorQ: Int,
      quantized: Vector[Int],
      byteStart: Int,
      byteEnd: Int
  ) {
    require(quantized.length == TileValues)
  }

  final case class DecodedFrame(
      header: GlobalHeader,
      tiles: Vector[DecodedTile],
      quantizedValues: Vector[Int],
      reconstructedBits: Vector[Int]
  ) {
    require(tiles.length == header.numTiles)
    require(quantizedValues.length == header.nElements)
    require(reconstructedBits.length == header.nElements)
  }

  final case class FidelityViolation(
      index: Int,
      inputBits: Int,
      reconstructedBits: Int
  )

  def decode(stream: IndexedSeq[Byte]): DecodedFrame = {
    require(
      stream.length >= GlobalHeaderBytes,
      s"FlowSZ stream has ${stream.length} bytes, shorter than the $GlobalHeaderBytes-byte header"
    )

    val magic = readLe32(stream, 0)
    require(magic == Magic, f"invalid FlowSZ magic 0x$magic%08x")
    val descriptor = readLe32(stream, 4)
    require(
      descriptor == Descriptor,
      f"unsupported FlowSZ descriptor 0x$descriptor%08x"
    )

    val nUnsigned = Integer.toUnsignedLong(readLe32(stream, 8))
    require(nUnsigned > 0L, "FlowSZ frame length must be positive")
    require(
      nUnsigned <= Int.MaxValue.toLong,
      s"test oracle cannot materialize $nUnsigned output values"
    )
    val nElements = nUnsigned.toInt
    val errorBoundBits = readLe32(stream, 12)
    val errorBound = java.lang.Float.intBitsToFloat(errorBoundBits)
    require(
      java.lang.Float.isFinite(errorBound) && errorBound > 0.0f,
      f"invalid FlowSZ float32 error bound 0x$errorBoundBits%08x"
    )

    val numTilesUnsigned = Integer.toUnsignedLong(readLe32(stream, 16))
    val expectedTiles = (nUnsigned + TileValues - 1L) / TileValues
    require(
      numTilesUnsigned == expectedTiles,
      s"FlowSZ header declares $numTilesUnsigned tiles, expected $expectedTiles"
    )
    require(numTilesUnsigned <= Int.MaxValue.toLong)
    val numTiles = numTilesUnsigned.toInt
    val flags = readLe32(stream, 20)
    require(
      flags == FinalFlags,
      f"unsupported FlowSZ global flags 0x$flags%08x"
    )

    var cursor = GlobalHeaderBytes
    val decodedTiles = Vector.newBuilder[DecodedTile]
    val allQuantized = Vector.newBuilder[Int]

    for (tile <- 0 until numTiles) {
      val tileStart = cursor
      requireAvailable(stream, cursor, TileHeaderBytes, s"tile $tile header")
      val headerBytes = Vector.tabulate(BlocksPerTile)(block => u8(stream(cursor + block)))
      cursor += TileHeaderBytes

      val anchored = (headerBytes.head & AnchorFlag) != 0
      val raw = (headerBytes.head & RawFlag) != 0
      headerBytes.tail.zipWithIndex.foreach { case (value, index) =>
        require(
          (value & FollowingReservedMask) == 0,
          f"tile $tile block ${index + 1} sets reserved bits: 0x$value%02x"
        )
      }
      require(!raw, s"tile $tile uses raw-tile mode, which hardware FlowSZ does not emit")

      val blocks = headerBytes.map { value =>
        BlockHeader(
          order = if ((value & Lz2Flag) != 0) 2 else 1,
          rate = value & RateMask
        )
      }
      val tileHeader = TileHeader(anchored, rawTile = false, blocks)

      val anchorQ = if (anchored) {
        requireAvailable(stream, cursor, 4, s"tile $tile anchor")
        val value = readLe32(stream, cursor)
        cursor += 4
        value
      } else 0

      val tileQuantized = Vector.newBuilder[Int]
      var previous1 = 0
      var previous2 = 0

      for (block <- 0 until BlocksPerTile) {
        val blockHeader = blocks(block)
        val residuals = if (blockHeader.rate == 0) {
          Vector.fill(BlockValues)(0)
        } else {
          val recordBytes = 4 + 4 * blockHeader.rate
          requireAvailable(stream, cursor, recordBytes, s"tile $tile block $block record")
          val signs = readBe32(stream, cursor)
          cursor += 4
          val magnitudes = Array.fill(BlockValues)(0)
          for (plane <- 0 until blockHeader.rate) {
            for (group <- 0 until 4) {
              val packed = u8(stream(cursor))
              cursor += 1
              for (within <- 0 until 8) {
                val element = group * 8 + within
                magnitudes(element) |= ((packed >>> (7 - within)) & 1) << plane
              }
            }
          }
          Vector.tabulate(BlockValues) { element =>
            if (((signs >>> (31 - element)) & 1) != 0)
              -magnitudes(element)
            else magnitudes(element)
          }
        }

        residuals.foreach { residual =>
          val shiftedQ = if (blockHeader.order == 2) {
            wrap32(BigInt(2) * previous1 - previous2 + residual)
          } else {
            wrap32(BigInt(previous1) + residual)
          }
          previous2 = previous1
          previous1 = shiftedQ
          tileQuantized += wrap32(BigInt(shiftedQ) + anchorQ)
        }
      }

      val quantized = tileQuantized.result()
      allQuantized ++= quantized
      decodedTiles += DecodedTile(
        index = tile,
        header = tileHeader,
        anchorQ = anchorQ,
        quantized = quantized,
        byteStart = tileStart,
        byteEnd = cursor
      )
    }

    require(
      cursor == stream.length,
      s"FlowSZ stream has ${stream.length - cursor} trailing bytes"
    )

    val header = GlobalHeader(nElements, errorBoundBits, numTiles, flags)
    val quantizedValues = allQuantized.result().take(nElements)
    val errorExponent = (errorBoundBits >>> 23) & 0xff
    val errorFraction = errorBoundBits & 0x7fffff
    val effectiveBoundBits = if (errorExponent != 0) {
      errorExponent << 23
    } else {
      Integer.highestOneBit(errorFraction)
    }
    val effectiveBound = java.lang.Float.intBitsToFloat(effectiveBoundBits)
    val step = (2.0f * effectiveBound).toFloat
    require(
      java.lang.Float.isFinite(step) && step > 0.0f,
      "FlowSZ error bound produces a non-finite or zero reconstruction step"
    )
    val reconstructed = quantizedValues.map { q =>
      java.lang.Float.floatToRawIntBits((q.toFloat * step).toFloat)
    }
    DecodedFrame(header, decodedTiles.result(), quantizedValues, reconstructed)
  }

  /** Exact real-number comparison for three finite IEEE-754 binary32 values.
    *
    * No rounded floating-point subtraction is used, so the checker cannot
    * accidentally accept an error that rounded down to the requested bound.
    */
  def withinAbsoluteError(
      inputBits: Int,
      reconstructedBits: Int,
      errorBoundBits: Int
  ): Boolean = {
    val input = finiteDyadic(inputBits, "input")
    val reconstructed = finiteDyadic(reconstructedBits, "reconstruction")
    val errorBound = finiteDyadic(errorBoundBits, "error bound")
    require(errorBound._1 > 0, "error bound must be positive")

    val commonExponent = math.min(math.min(input._2, reconstructed._2), errorBound._2)
    val inputInteger = input._1 << (input._2 - commonExponent)
    val reconstructedInteger = reconstructed._1 << (reconstructed._2 - commonExponent)
    val boundInteger = errorBound._1 << (errorBound._2 - commonExponent)
    (inputInteger - reconstructedInteger).abs <= boundInteger
  }

  def fidelityViolations(
      inputBits: IndexedSeq[Int],
      reconstructedBits: IndexedSeq[Int],
      errorBoundBits: Int
  ): Vector[FidelityViolation] = {
    require(
      inputBits.length == reconstructedBits.length,
      "input and reconstruction lengths differ"
    )
    inputBits.indices.collect {
      case index
          if !withinAbsoluteError(
            inputBits(index),
            reconstructedBits(index),
            errorBoundBits
          ) =>
        FidelityViolation(index, inputBits(index), reconstructedBits(index))
    }.toVector
  }

  private def u8(value: Byte): Int = value & 0xff

  private def requireAvailable(
      stream: IndexedSeq[Byte],
      offset: Int,
      count: Int,
      context: String
  ): Unit = {
    require(offset >= 0 && count >= 0)
    require(
      offset <= stream.length - count,
      s"truncated $context at byte $offset: need $count bytes, have ${stream.length - offset}"
    )
  }

  private def readLe32(stream: IndexedSeq[Byte], offset: Int): Int = {
    requireAvailable(stream, offset, 4, "little-endian word")
    u8(stream(offset)) |
      (u8(stream(offset + 1)) << 8) |
      (u8(stream(offset + 2)) << 16) |
      (u8(stream(offset + 3)) << 24)
  }

  private def readBe32(stream: IndexedSeq[Byte], offset: Int): Int = {
    requireAvailable(stream, offset, 4, "big-endian word")
    (u8(stream(offset)) << 24) |
      (u8(stream(offset + 1)) << 16) |
      (u8(stream(offset + 2)) << 8) |
      u8(stream(offset + 3))
  }

  private def wrap32(value: BigInt): Int = {
    val unsigned = value & BigInt("ffffffff", 16)
    if (unsigned.testBit(31)) (unsigned - (BigInt(1) << 32)).toInt
    else unsigned.toInt
  }

  /** Return `(signed significand, power-of-two exponent)` exactly. */
  private def finiteDyadic(bits: Int, label: String): (BigInt, Int) = {
    val exponentField = (bits >>> 23) & 0xff
    val fraction = bits & 0x7fffff
    require(exponentField != 0xff, f"$label is non-finite: 0x$bits%08x")
    val unsignedSignificand = if (exponentField == 0) {
      BigInt(fraction)
    } else {
      BigInt((1 << 23) | fraction)
    }
    val signedSignificand = if ((bits & 0x80000000) != 0) {
      -unsignedSignificand
    } else unsignedSignificand
    val exponent = if (exponentField == 0) -149 else exponentField - 127 - 23
    signedSignificand -> exponent
  }
}
