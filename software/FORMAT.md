# FlowSZ stream format

A frame holds a sequence of finite IEEE 754 binary32 values. The standalone
core and the Python encoder support 1 to 1,057,222,656 values per frame.
The [U280 host](../u280/README.md#run-and-verify) splits a file into frames
of up to 30,720 values by default to fit its on-chip output buffers.

The requested absolute error bound must be a binary32 value in the range
`2^-128 <= bound < 2^127`. The encoder sets `epsilon_b` to the largest power
of two at or below the bound. It divides each value by `2 * epsilon_b` and
rounds to the nearest integer with ties to even. The decoder multiplies the
integer by the same step.

For a successful frame, each quantized integer fits in a signed 32-bit word
and is exactly representable in binary32. Multiplication by the step produces
a finite value without additional rounding. The absolute error is therefore
at most half a step.

## Frame header

Each FlowSZ frame starts with the four-byte signature `FSZ2`, which gives
the sample files their `.fsz2` extension. The 24-byte header contains six
little-endian 32-bit words.

| Byte offset | Contents |
| --- | --- |
| 0 | ASCII `FSZ2` |
| 4 | Four bytes for format, type, log2 tile size and log2 block size, in order (`2, 1, 8, 5`) |
| 8 | Original value count |
| 12 | Binary32 bits of the requested absolute bound |
| 16 | Number of tiles |
| 20 | Feature flags (`0x19` for hardware output, `0x18` for tile-wide prediction) |

## Tiles and blocks

Each tile holds eight blocks of 32 values. Eight descriptor bytes precede
an optional little-endian signed 32-bit anchor and the block records.
The hardware chooses the anchor from the first block. It pads the last tile
with zeros and the decoder returns only the original number of values.

| Descriptor bits | Meaning |
| --- | --- |
| 0–4 | Number of magnitude planes |
| 5 | Reserved, always zero |
| 6 | Stored anchor present, valid only on the first descriptor |
| 7 | First-order prediction when clear, second-order prediction when set |

A block with zero magnitude planes has no payload. Otherwise, its record
starts with a 32-bit sign map followed by 32-bit magnitude planes from
least to most significant. Each word is stored most-significant byte first.
Bit 31 corresponds to the first value in the block. A set sign bit marks
a negative residual. The maximum record size is 128 bytes.

## Reconstruction

Start each tile with two zero history values. Let `p1` be the most recent
anchor-adjusted integer and `p2` the one before it. For each residual `d`,
recover the current anchor-adjusted integer `u` with the selected predictor.

- First order uses `u = p1 + d`.
- Second order uses `u = 2 * p1 - p2 + d`.

Update the history with `p2 = p1` and then `p1 = u`, including at block
boundaries. Add the tile anchor (zero if absent) to `u` to recover the
quantized integer. Prediction and anchor arithmetic wrap modulo 2^32.
Interpret the result as a signed 32-bit integer and multiply by the step.

With flags `0x19`, bit 7 selects the predictor independently for each block.
With `0x18`, only the first descriptor selects the predictor, and bit 7
must be clear in the remaining seven descriptors.

## Failed frames

The core rejects nonfinite inputs, unsupported quantization results,
unencodable residuals, invalid frame lengths and insufficient output space.
Discard all writes from a failed frame and retain the source data.
