#include "flowsz_decoder.hpp"

#include <cmath>
#include <cstdint>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

std::vector<std::uint8_t> read_file(const std::string &path) {
  std::ifstream file(path, std::ios::binary | std::ios::ate);
  if (!file) throw std::runtime_error("cannot open " + path);
  const auto end = file.tellg();
  if (end <= 0) throw std::runtime_error("empty file: " + path);
  std::vector<std::uint8_t> result(static_cast<std::size_t>(end));
  file.seekg(0);
  file.read(reinterpret_cast<char *>(result.data()),
            static_cast<std::streamsize>(result.size()));
  if (!file) throw std::runtime_error("cannot read " + path);
  return result;
}

}  // namespace

int main(int argc, char **argv) {
  try {
    if (argc != 4) {
      std::cerr << "usage: " << argv[0]
                << " SOURCE.f32 PAYLOAD.fsz2 EXPECTED_BOUND_BITS\n";
      return 2;
    }
    const auto source = read_file(argv[1]);
    const auto payload = read_file(argv[2]);
    std::size_t consumed = 0;
    const auto parsed = std::stoull(argv[3], &consumed, 0);
    if (consumed != std::string(argv[3]).size() || parsed > 0xffffffffull)
      throw std::runtime_error("invalid expected-bound bits");
    flowsz::VerificationMetrics metrics;
    flowsz::verify_frame(payload.data(), payload.size(), source.data(),
                       source.size(), static_cast<std::uint32_t>(parsed), metrics);
    const double rmse = std::sqrt(double(metrics.squared_error / metrics.values));
    std::cout << std::setprecision(17)
              << "PASS frames=" << metrics.frames << " values=" << metrics.values
              << " violations=" << metrics.violations
              << " max_abs_error=" << metrics.max_abs_error
              << " rmse=" << rmse << '\n';
    return 0;
  } catch (const std::exception &error) {
    std::cerr << "FAIL " << error.what() << '\n';
    return 1;
  }
}
