#pragma once

#include <cstddef>
#include <cstdint>

namespace flowsz {

struct VerificationMetrics {
  std::uint64_t frames = 0;
  std::uint64_t values = 0;
  std::uint64_t violations = 0;
  long double squared_error = 0.0L;
  double max_abs_error = 0.0;
};

// Decode one frame and compare it with the corresponding binary32 input.
// Accumulate error statistics across calls. A malformed frame, a mismatched
// bound or a reconstruction outside the requested bound raises an exception.
void verify_frame(const std::uint8_t *stream, std::size_t stream_bytes,
                  const std::uint8_t *source, std::size_t source_bytes,
                  std::uint32_t expected_bound_bits,
                  VerificationMetrics &metrics);

}  // namespace flowsz
