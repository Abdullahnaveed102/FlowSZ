#pragma once

#include <xrt/xrt_bo.h>
#include <xrt/xrt_device.h>
#include <xrt/xrt_kernel.h>

#include <algorithm>
#include <cstdint>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

namespace flowsz::u280 {

constexpr std::size_t kStatusBytes = 256;
constexpr std::size_t kOutputStride = 131072;
constexpr std::size_t kMaxPayloadBytes = kOutputStride - kStatusBytes;
constexpr std::uint32_t kStatusMagic = 0x555a5346;
constexpr std::uint32_t kStatusVersion = 2;

inline std::uint32_t parse_unsigned(const std::string &text,
                                   const std::string &option) {
  std::size_t consumed = 0;
  unsigned long long value;
  try {
    value = std::stoull(text, &consumed, 0);
  } catch (const std::exception &) {
    throw std::runtime_error("invalid value for " + option + ": " + text);
  }
  if (text.find('-') != std::string::npos || consumed != text.size() ||
      value > std::numeric_limits<std::uint32_t>::max())
    throw std::runtime_error("invalid value for " + option + ": " + text);
  return static_cast<std::uint32_t>(value);
}

inline bool valid_bound(std::uint32_t bits) {
  // The effective power-of-two bound has an exponent from -128 to 126.
  return bits >= 0x00200000u && bits < 0x7f000000u;
}

inline std::vector<std::uint8_t> read_file(const std::string &path) {
  std::ifstream file(path, std::ios::binary | std::ios::ate);
  if (!file) throw std::runtime_error("cannot open " + path);
  const auto end = file.tellg();
  if (end <= 0) throw std::runtime_error("empty or unreadable file: " + path);
  std::vector<std::uint8_t> bytes(static_cast<std::size_t>(end));
  file.seekg(0);
  file.read(reinterpret_cast<char *>(bytes.data()),
            static_cast<std::streamsize>(bytes.size()));
  if (!file) throw std::runtime_error("cannot read " + path);
  return bytes;
}

inline void write_file(const std::filesystem::path &path,
                       const std::uint8_t *data, std::size_t size) {
  std::ofstream file(path, std::ios::binary);
  if (!file) throw std::runtime_error("cannot create " + path.string());
  file.write(reinterpret_cast<const char *>(data),
             static_cast<std::streamsize>(size));
  if (!file) throw std::runtime_error("cannot write " + path.string());
}

inline std::size_t checked_multiply(std::size_t a, std::size_t b) {
  if (b && a > std::numeric_limits<std::size_t>::max() / b)
    throw std::runtime_error("allocation size overflow");
  return a * b;
}

inline std::size_t round_up_4096(std::size_t value) {
  if (value > std::numeric_limits<std::size_t>::max() - 4095)
    throw std::runtime_error("allocation size overflow");
  return std::max<std::size_t>(4096, (value + 4095) & ~std::size_t(4095));
}

inline std::uint32_t load_u32(const std::uint8_t *bytes, std::size_t offset) {
  std::uint32_t value;
  std::memcpy(&value, bytes + offset, sizeof(value));
  return value;
}

inline std::uint64_t load_u64(const std::uint8_t *bytes, std::size_t offset) {
  std::uint64_t value;
  std::memcpy(&value, bytes + offset, sizeof(value));
  return value;
}

// The first 256 bytes of each output slot hold status and profiling data.
// Both host programs read these fields from the first 512-bit status word
// in FlowSZKernel.sv. The last frame reports elapsed cycles for the batch.
struct Status {
  std::uint32_t magic;
  std::uint32_t version;
  std::uint32_t success;
  std::uint32_t error;
  std::uint64_t compressed_bytes;
  std::uint32_t accepted_values;
  std::uint64_t wall_cycles;
};

inline Status parse_status(const std::uint8_t *bytes) {
  return Status{
      load_u32(bytes, 0),  load_u32(bytes, 4),   load_u32(bytes, 8),
      load_u32(bytes, 12), load_u64(bytes, 16),  load_u32(bytes, 24),
      load_u64(bytes, 32)};
}

struct CoreContext {
  xrt::kernel kernel;
  xrt::bo even_bo;
  xrt::bo odd_bo;
  xrt::bo output_bo;
  std::uint8_t *even;
  std::uint8_t *odd;
  std::uint8_t *output;

  CoreContext(xrt::device &device, const xrt::uuid &uuid,
              const std::string &cu_name, std::size_t lane_allocation,
              std::size_t output_allocation)
      : kernel(device, uuid, "FlowSZKernel:{" + cu_name + "}"),
        even_bo(device, lane_allocation, kernel.group_id(0)),
        odd_bo(device, lane_allocation, kernel.group_id(1)),
        output_bo(device, output_allocation, kernel.group_id(2)),
        even(even_bo.map<std::uint8_t *>()),
        odd(odd_bo.map<std::uint8_t *>()),
        output(output_bo.map<std::uint8_t *>()) {}
};

}  // namespace flowsz::u280
