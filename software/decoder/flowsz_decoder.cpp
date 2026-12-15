#include "flowsz_decoder.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstring>
#include <limits>
#include <sstream>
#include <stdexcept>
#include <string>

namespace flowsz {
namespace {

constexpr std::size_t kHeaderBytes = 24;
constexpr std::size_t kTileValues = 256;
constexpr std::size_t kBlockValues = 32;
constexpr std::size_t kBlocksPerTile = 8;
constexpr std::uint32_t kPerBlockModes = 1u << 0;
constexpr std::uint32_t kTilePredictionFlags = 0x18;
constexpr std::uint32_t kBlockPredictionFlags = kTilePredictionFlags | kPerBlockModes;
constexpr std::uint8_t kLz2Flag = 0x80;
constexpr std::uint8_t kAnchorFlag = 0x40;
constexpr std::uint8_t kReservedBit = 0x20;
constexpr std::uint8_t kRateMask = 0x1f;

[[noreturn]] void fail(const std::string &message) {
  throw std::runtime_error("FlowSZ verification: " + message);
}

void require_bytes(std::size_t cursor, std::size_t count, std::size_t size,
                   const char *what) {
  if (cursor > size || count > size - cursor)
    fail(std::string("stream ends inside ") + what);
}

std::uint32_t load_u32_le(const std::uint8_t *bytes) {
  return std::uint32_t(bytes[0]) | (std::uint32_t(bytes[1]) << 8) |
         (std::uint32_t(bytes[2]) << 16) | (std::uint32_t(bytes[3]) << 24);
}

float float_from_bits(std::uint32_t bits) {
  float value;
  std::memcpy(&value, &bits, sizeof(value));
  return value;
}

std::int32_t signed_from_bits(std::uint32_t bits) {
  std::int32_t value;
  std::memcpy(&value, &bits, sizeof(value));
  return value;
}

std::uint32_t bits_from_signed(std::int32_t value) {
  std::uint32_t bits;
  std::memcpy(&bits, &value, sizeof(bits));
  return bits;
}

float quantizer_step(float requested_bound) {
  if (!(requested_bound > 0.0f) || !std::isfinite(requested_bound))
    fail("header error bound is not finite and positive");
  const int exponent = std::ilogb(requested_bound);
  if (exponent < -128 || exponent > 126)
    fail("power-of-two bound exponent is outside the supported domain");
  const float step = std::ldexp(1.0f, exponent + 1);
  if (!(step > 0.0f) || !std::isfinite(step))
    fail("invalid reconstructed quantizer step");
  return step;
}

std::array<std::int32_t, kBlockValues> decode_record(
    const std::uint8_t *stream, std::size_t size, std::size_t &cursor,
    std::uint8_t rate) {
  std::array<std::int32_t, kBlockValues> residuals{};
  if (rate == 0) return residuals;
  const std::size_t record_bytes = 4 + 4 * std::size_t(rate);
  require_bytes(cursor, record_bytes, size, "residual record");
  const std::uint32_t signs = (std::uint32_t(stream[cursor]) << 24) |
                              (std::uint32_t(stream[cursor + 1]) << 16) |
                              (std::uint32_t(stream[cursor + 2]) << 8) |
                              std::uint32_t(stream[cursor + 3]);
  cursor += 4;
  std::array<std::uint32_t, kBlockValues> magnitudes{};
  for (std::uint8_t bit = 0; bit < rate; ++bit) {
    for (std::size_t group = 0; group < 4; ++group) {
      const std::uint8_t packed = stream[cursor++];
      for (std::size_t within = 0; within < 8; ++within) {
        const std::size_t element = group * 8 + within;
        magnitudes[element] |=
            std::uint32_t((packed >> (7 - within)) & 1u) << bit;
      }
    }
  }
  for (std::size_t index = 0; index < kBlockValues; ++index) {
    if (magnitudes[index] > std::uint32_t(std::numeric_limits<std::int32_t>::max()))
      fail("residual magnitude exceeds signed-magnitude domain");
    const std::int32_t magnitude = static_cast<std::int32_t>(magnitudes[index]);
    residuals[index] = (signs & (std::uint32_t(1) << (31 - index)))
                           ? -magnitude
                           : magnitude;
  }
  return residuals;
}

void compare_value(float original, float reconstructed, float bound,
                   VerificationMetrics &metrics) {
  if (!std::isfinite(original)) fail("nonfinite input value");
  const double error = std::fabs(double(original) - double(reconstructed));
  ++metrics.values;
  metrics.squared_error += static_cast<long double>(error) * error;
  metrics.max_abs_error = std::max(metrics.max_abs_error, error);
  if (error > double(bound)) {
    ++metrics.violations;
    std::ostringstream message;
    message << "error " << error << " exceeds bound " << bound
            << " at input value " << (metrics.values - 1);
    fail(message.str());
  }
}

}  // namespace

void verify_frame(const std::uint8_t *stream, std::size_t stream_bytes,
                  const std::uint8_t *source, std::size_t source_bytes,
                  std::uint32_t expected_bound_bits,
                  VerificationMetrics &metrics) {
  if (!stream || !source) fail("null input pointer");
  require_bytes(0, kHeaderBytes, stream_bytes, "frame header");
  if (std::memcmp(stream, "FSZ2", 4) != 0) fail("bad frame magic");
  if (stream[4] != 2 || stream[5] != 1 || stream[6] != 8 || stream[7] != 5)
    fail("unsupported version, datatype, tile size, or block size");
  const std::uint32_t elements = load_u32_le(stream + 8);
  const std::uint32_t bound_bits = load_u32_le(stream + 12);
  const std::uint32_t tiles = load_u32_le(stream + 16);
  const std::uint32_t flags = load_u32_le(stream + 20);
  if (!elements || source_bytes != std::size_t(elements) * 4)
    fail("source length does not match frame element count");
  if (bound_bits != expected_bound_bits)
    fail("frame bound bits do not match the requested bound");
  if (tiles != (std::uint64_t(elements) + kTileValues - 1) / kTileValues)
    fail("tile count does not match frame element count");
  if (flags != kTilePredictionFlags && flags != kBlockPredictionFlags)
    fail("unsupported frame feature flags");

  const float bound = float_from_bits(bound_bits);
  const float step = quantizer_step(bound);
  std::size_t cursor = kHeaderBytes;
  std::size_t value_index = 0;
  for (std::uint32_t tile = 0; tile < tiles; ++tile) {
    require_bytes(cursor, kBlocksPerTile, stream_bytes, "tile header");
    std::array<std::uint8_t, kBlocksPerTile> descriptors{};
    std::copy_n(stream + cursor, kBlocksPerTile, descriptors.begin());
    cursor += kBlocksPerTile;
    for (std::size_t block = 1; block < kBlocksPerTile; ++block)
      if (descriptors[block] & 0x60) fail("reserved descriptor bit is set");
    const bool anchor_present = descriptors[0] & kAnchorFlag;
    if (descriptors[0] & kReservedBit) fail("reserved descriptor bit is set");

    std::uint32_t anchor_bits = 0;
    if (anchor_present) {
      require_bytes(cursor, 4, stream_bytes, "tile anchor");
      anchor_bits = load_u32_le(stream + cursor);
      cursor += 4;
    }
    std::uint32_t previous_1 = 0;
    std::uint32_t previous_2 = 0;
    const bool per_block = flags & kPerBlockModes;
    const bool tile_lz2 = descriptors[0] & kLz2Flag;
    if (!per_block)
      for (std::size_t block = 1; block < kBlocksPerTile; ++block)
        if (descriptors[block] & kLz2Flag)
          fail("tile-wide stream sets a per-block mode bit");

    for (std::size_t block = 0; block < kBlocksPerTile; ++block) {
      const std::uint8_t rate = descriptors[block] & kRateMask;
      const bool lz2 = per_block ? bool(descriptors[block] & kLz2Flag) : tile_lz2;
      const auto residuals = decode_record(stream, stream_bytes, cursor, rate);
      for (std::size_t within = 0; within < kBlockValues; ++within) {
        const std::uint32_t residual_bits = bits_from_signed(residuals[within]);
        const std::uint32_t current = lz2
            ? std::uint32_t(previous_1 + previous_1 - previous_2 + residual_bits)
            : std::uint32_t(previous_1 + residual_bits);
        previous_2 = previous_1;
        previous_1 = current;
        const std::int32_t quantized = signed_from_bits(current + anchor_bits);
        if (double(float(quantized)) != double(quantized))
          fail("decoded integer is not exactly representable in binary32");
        const float reconstructed = std::fma(float(quantized), step, 0.0f);
        if (!std::isfinite(reconstructed)) fail("nonfinite reconstruction");
        if (value_index < elements) {
          const float original =
              float_from_bits(load_u32_le(source + 4 * value_index));
          compare_value(original, reconstructed, bound, metrics);
          ++value_index;
        }
      }
    }
  }
  if (value_index != elements) fail("decoded value count is incomplete");
  if (cursor != stream_bytes) fail("trailing bytes after final tile");
  ++metrics.frames;
}

}  // namespace flowsz
