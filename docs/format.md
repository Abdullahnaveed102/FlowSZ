# Stream format and error contract

Inputs are finite IEEE-754 binary32 values. The positive binary32 absolute bound
is rounded down to a power of two, `epsilon_b`. Quantization uses
`q = roundTiesToEven(x / (2*epsilon_b))`; reconstruction uses `q*(2*epsilon_b)`.
Successful hardware frames have signed-32-bit quantized values that are exactly
representable in binary32, with finite, exact reconstruction scaling. The
absolute error is therefore at most `epsilon_b`, which does not exceed the
requested bound. Effective-bound exponents range from -128 through 126.

## Header

The 24-byte header contains six little-endian words:

| Offset | Value |
|---|---|
| 0 | ASCII `FSZ2` (the format identifier) |
| 4 | Bytes: version `2`, binary32 datatype `1`, tile log2 `8`, block log2 `5` |
| 8 | Original value count |
| 12 | Requested absolute-bound binary32 bits |
| 16 | Number of 256-value tiles |
| 20 | Feature flags: `0x19` for the hardware format |

Each tile contains eight 32-value blocks. Its eight descriptor bytes precede
an optional four-byte signed integer anchor and the block records. Descriptor
bits 4:0 give the magnitude-plane count; bit 7 selects second-order prediction.
In the first descriptor only, bit 6 marks the stored anchor. Bit 5 is reserved
and is not emitted by the hardware.

A rate-zero block has no payload. Otherwise its record contains a four-byte
sign map followed by `rate` four-byte magnitude planes, least-significant plane
first. Element zero occupies bit 31; each map/plane is serialized most-significant
byte first. A record occupies at most 128 bytes. Prediction and anchor arithmetic
wrap modulo 2^32. Predictor history carries between blocks and resets per tile.

The encoder selects among zero, `q0`, and the balanced integer anchor from the
first block. Blocks choose first- or second-order prediction independently.
The address writer reserves tile metadata, writes each block record once, then
fills the reserved metadata after the final block. The destination must support
addressed writes. Tail tiles are zero-padded; decoding returns only the original
value count.

Nonfinite inputs, unsupported quantization, unencodable residuals, malformed
input lengths, and insufficient output space produce a failed frame. The caller
discards its output and retains the source for a chosen fallback. The hardware
does not emit raw fallback tiles. The reference coding ablation can emit flags
`0x18` for one predictor per tile; this is not the production configuration.
