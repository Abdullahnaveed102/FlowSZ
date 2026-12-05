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

// Strictly parse one self-contained FlowSZ frame, reconstruct every value,
// and compare it with the corresponding binary32 source slice.  Throws on a
// malformed stream, unsupported feature, count/bound mismatch, non-finite
// result, or error-bound violation.  Production-board validation calls this
// only after the timed kernel/transfer interval has ended.
void verify_frame(const std::uint8_t *stream, std::size_t stream_bytes,
                  const std::uint8_t *source, std::size_t source_bytes,
                  std::uint32_t expected_bound_bits,
                  VerificationMetrics &metrics);

}  // namespace flowsz
