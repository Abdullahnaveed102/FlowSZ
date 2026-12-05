#include <xrt/xrt_bo.h>
#include <xrt/xrt_device.h>
#include <xrt/xrt_kernel.h>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <limits>
#include <memory>
#include <numeric>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

constexpr std::size_t kStatusBytes = 256;
constexpr std::size_t kOutputStride = 131072;
constexpr std::size_t kMaxPayloadBytes = kOutputStride - kStatusBytes;
constexpr std::uint32_t kStatusMagic = 0x555a5346;
constexpr std::uint32_t kStatusVersion = 2;

struct Options {
  std::string xclbin;
  std::string input;
  std::string expected;
  std::string dump_prefix;
  std::uint32_t cores = 0;
  std::uint32_t values = 0;
  std::uint32_t error_bound_bits = 0;
  std::uint32_t clock_mhz = 0;
  std::uint32_t frames = 64;
  std::uint32_t iterations = 1;
  std::uint32_t device_index = 0;
  std::uint64_t output_capacity = 0;
  bool transfer_every_iteration = false;
};

struct Status {
  std::uint32_t magic;
  std::uint32_t version;
  std::uint32_t success;
  std::uint32_t error;
  std::uint64_t compressed_bytes;
  std::uint32_t accepted_values;
  std::uint32_t launched_tiles;
  std::uint64_t wall_cycles;
  std::uint64_t core_total_cycles;
  std::uint64_t first_input_to_done_cycles;
  std::uint64_t input_cycles;
  std::uint64_t source_stall_cycles;
  std::uint64_t input_backpressure_cycles;
  std::uint64_t padding_cycles;
  std::uint64_t finalizer_busy_cycles;
  std::uint64_t replay_busy_cycles;
  std::uint64_t packer_busy_cycles;
  std::uint64_t output_cycles;
  std::uint64_t output_stall_cycles;
  std::uint64_t tile_bank_stall_cycles;
  std::uint64_t group_bank_stall_cycles;
  std::uint64_t emitted_beats;
  std::uint64_t emitted_bytes;
  std::uint32_t frame_index;
};

[[noreturn]] void usage(const char *program, const std::string &error = {}) {
  if (!error.empty()) std::cerr << "error: " << error << "\n\n";
  std::cerr
      << "usage: " << program
      << " --xclbin FILE --input FILE --cores N --values N\n"
      << "       --error-bound-bits HEX --clock-mhz N [options]\n\n"
      << "options:\n"
      << "  --expected FILE          byte-exact FSZ2 golden for every CU/frame\n"
      << "  --dump-prefix PATH       save first FSZ2 frame as PATH.coreN.fsz2\n"
      << "  --frames N               frames per CU per launch (default 64)\n"
      << "  --iterations N           repeated concurrent launches (default 1)\n"
      << "  --device N               XRT device index (default 0)\n"
      << "  --output-capacity N      payload bytes per frame (max 130816)\n"
      << "  --transfer-every-iteration  include every H2D/D2H sync in timing\n";
  if (error.empty()) std::exit(0);
  throw std::runtime_error("invalid command line");
}

std::uint64_t parse_unsigned(const std::string &text, const char *option) {
  std::size_t consumed = 0;
  unsigned long long value = 0;
  try {
    value = std::stoull(text, &consumed, 0);
  } catch (const std::exception &) {
    throw std::runtime_error(std::string("invalid value for ") + option +
                             ": " + text);
  }
  if (consumed != text.size())
    throw std::runtime_error(std::string("invalid value for ") + option +
                             ": " + text);
  return static_cast<std::uint64_t>(value);
}

Options parse_options(int argc, char **argv) {
  Options options;
  for (int i = 1; i < argc; ++i) {
    const std::string key = argv[i];
    if (key == "--help" || key == "-h") usage(argv[0]);
    if (key == "--transfer-every-iteration") {
      options.transfer_every_iteration = true;
      continue;
    }
    if (i + 1 >= argc) usage(argv[0], "missing value after " + key);
    const std::string value = argv[++i];
    if (key == "--xclbin") options.xclbin = value;
    else if (key == "--input") options.input = value;
    else if (key == "--expected") options.expected = value;
    else if (key == "--dump-prefix") options.dump_prefix = value;
    else if (key == "--cores")
      options.cores = static_cast<std::uint32_t>(parse_unsigned(value, key.c_str()));
    else if (key == "--values")
      options.values = static_cast<std::uint32_t>(parse_unsigned(value, key.c_str()));
    else if (key == "--error-bound-bits")
      options.error_bound_bits =
          static_cast<std::uint32_t>(parse_unsigned(value, key.c_str()));
    else if (key == "--clock-mhz")
      options.clock_mhz =
          static_cast<std::uint32_t>(parse_unsigned(value, key.c_str()));
    else if (key == "--frames")
      options.frames =
          static_cast<std::uint32_t>(parse_unsigned(value, key.c_str()));
    else if (key == "--iterations")
      options.iterations =
          static_cast<std::uint32_t>(parse_unsigned(value, key.c_str()));
    else if (key == "--device")
      options.device_index =
          static_cast<std::uint32_t>(parse_unsigned(value, key.c_str()));
    else if (key == "--output-capacity")
      options.output_capacity = parse_unsigned(value, key.c_str());
    else
      usage(argv[0], "unknown option: " + key);
  }
  if (options.xclbin.empty() || options.input.empty() || !options.cores ||
      !options.values || !options.clock_mhz || !options.frames ||
      !options.iterations)
    usage(argv[0], "xclbin, input, cores, values, clock, frames, and iterations are required");
  if (options.cores != 1 && options.cores != 2 && options.cores != 4 && options.cores != 8)
    usage(argv[0], "cores must be 1, 2, 4, or 8");
  return options;
}

std::vector<std::uint8_t> read_file(const std::string &path) {
  std::ifstream file(path, std::ios::binary | std::ios::ate);
  if (!file) throw std::runtime_error("cannot open " + path);
  const auto end = file.tellg();
  if (end < 0) throw std::runtime_error("cannot size " + path);
  std::vector<std::uint8_t> bytes(static_cast<std::size_t>(end));
  file.seekg(0);
  if (!bytes.empty())
    file.read(reinterpret_cast<char *>(bytes.data()),
              static_cast<std::streamsize>(bytes.size()));
  if (!file) throw std::runtime_error("cannot read " + path);
  return bytes;
}

void write_file(const std::string &path, const std::uint8_t *data,
                std::size_t size) {
  std::ofstream file(path, std::ios::binary);
  if (!file) throw std::runtime_error("cannot create " + path);
  file.write(reinterpret_cast<const char *>(data),
             static_cast<std::streamsize>(size));
  if (!file) throw std::runtime_error("cannot write " + path);
}

std::size_t checked_multiply(std::size_t a, std::size_t b) {
  if (b && a > std::numeric_limits<std::size_t>::max() / b)
    throw std::runtime_error("allocation size overflow");
  return a * b;
}

std::size_t round_up_4096(std::size_t value) {
  if (value > std::numeric_limits<std::size_t>::max() - 4095)
    throw std::runtime_error("allocation size overflow");
  return std::max<std::size_t>(4096, (value + 4095) & ~std::size_t(4095));
}

std::uint32_t load_u32(const std::uint8_t *bytes, std::size_t offset) {
  std::uint32_t value;
  std::memcpy(&value, bytes + offset, sizeof(value));
  return value;
}

std::uint64_t load_u64(const std::uint8_t *bytes, std::size_t offset) {
  std::uint64_t value;
  std::memcpy(&value, bytes + offset, sizeof(value));
  return value;
}

Status parse_status(const std::uint8_t *bytes) {
  return Status{
      load_u32(bytes, 0),   load_u32(bytes, 4),   load_u32(bytes, 8),
      load_u32(bytes, 12),  load_u64(bytes, 16),  load_u32(bytes, 24),
      load_u32(bytes, 28),  load_u64(bytes, 32),  load_u64(bytes, 40),
      load_u64(bytes, 48),  load_u64(bytes, 56),  load_u64(bytes, 64),
      load_u64(bytes, 72),  load_u64(bytes, 80),  load_u64(bytes, 88),
      load_u64(bytes, 96),  load_u64(bytes, 104), load_u64(bytes, 112),
      load_u64(bytes, 120), load_u64(bytes, 128), load_u64(bytes, 136),
      load_u64(bytes, 144), load_u64(bytes, 152), load_u32(bytes, 160)};
}

double percentile(std::vector<double> values, double p) {
  std::sort(values.begin(), values.end());
  const double position = p * double(values.size() - 1);
  const std::size_t low = static_cast<std::size_t>(position);
  const std::size_t high = std::min(low + 1, values.size() - 1);
  const double fraction = position - double(low);
  return values[low] * (1.0 - fraction) + values[high] * fraction;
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
      : kernel(device, uuid,
               "FlowSZKernel:{" + cu_name + "}"),
        even_bo(device, lane_allocation, kernel.group_id(0)),
        odd_bo(device, lane_allocation, kernel.group_id(1)),
        output_bo(device, output_allocation, kernel.group_id(2)),
        even(even_bo.map<std::uint8_t *>()),
        odd(odd_bo.map<std::uint8_t *>()),
        output(output_bo.map<std::uint8_t *>()) {}
};

}  // namespace

int main(int argc, char **argv) {
  try {
    Options options = parse_options(argc, argv);
    const auto input = read_file(options.input);
    const auto expected = options.expected.empty()
                              ? std::vector<std::uint8_t>{}
                              : read_file(options.expected);
    if (std::uint64_t(options.values) * 4 != input.size())
      throw std::runtime_error("input size is not exactly values * sizeof(float)");
    if (!expected.empty() && expected.size() > kMaxPayloadBytes)
      throw std::runtime_error("golden payload exceeds one writer frame");
    if (!options.output_capacity)
      options.output_capacity = expected.empty() ? kMaxPayloadBytes : expected.size();
    if (options.output_capacity > kMaxPayloadBytes ||
        (!expected.empty() && options.output_capacity < expected.size()))
      throw std::runtime_error("invalid per-frame output capacity");

    const std::size_t beats = (input.size() + 63) / 64;
    const std::size_t lane_beats = (beats + 1) / 2;
    const std::size_t lane_stride = round_up_4096(lane_beats * 64);
    const std::size_t lane_allocation = checked_multiply(lane_stride, options.frames);
    const std::size_t output_allocation = checked_multiply(kOutputStride, options.frames);

    xrt::device device(options.device_index);
    const auto uuid = device.load_xclbin(options.xclbin);
    std::vector<std::unique_ptr<CoreContext>> cores;
    cores.reserve(options.cores);
    for (std::uint32_t core = 0; core < options.cores; ++core) {
      const std::string cu_name =
          "FlowSZKernel_" + std::to_string(core + 1);
      cores.emplace_back(std::make_unique<CoreContext>(
          device, uuid, cu_name, lane_allocation, output_allocation));
      auto &context = *cores.back();
      std::fill(context.even, context.even + lane_allocation, 0);
      std::fill(context.odd, context.odd + lane_allocation, 0);
      std::fill(context.output, context.output + output_allocation, 0);
      for (std::uint32_t frame = 0; frame < options.frames; ++frame) {
        for (std::size_t beat = 0; beat < beats; ++beat) {
          std::uint8_t *lane = (beat & 1) ? context.odd : context.even;
          const std::size_t destination =
              std::size_t(frame) * lane_stride + (beat / 2) * 64;
          const std::size_t source = beat * 64;
          const std::size_t count =
              std::min<std::size_t>(64, input.size() - source);
          std::copy_n(input.data() + source, count, lane + destination);
        }
      }
      context.even_bo.sync(XCL_BO_SYNC_BO_TO_DEVICE, lane_allocation, 0);
      context.odd_bo.sync(XCL_BO_SYNC_BO_TO_DEVICE, lane_allocation, 0);
      context.output_bo.sync(XCL_BO_SYNC_BO_TO_DEVICE, output_allocation, 0);
    }

    std::vector<double> launch_us;
    launch_us.reserve(options.iterations);
    for (std::uint32_t iteration = 0; iteration < options.iterations; ++iteration) {
      const auto begin = std::chrono::steady_clock::now();
      if (options.transfer_every_iteration) {
        for (auto &context : cores) {
          context->even_bo.sync(XCL_BO_SYNC_BO_TO_DEVICE, lane_allocation, 0);
          context->odd_bo.sync(XCL_BO_SYNC_BO_TO_DEVICE, lane_allocation, 0);
        }
      }
      std::vector<xrt::run> runs;
      runs.reserve(options.cores);
      for (auto &context : cores) {
        runs.emplace_back(context->kernel(
            context->even_bo, context->odd_bo, context->output_bo,
            options.values, options.error_bound_bits, options.output_capacity,
            options.frames, lane_stride, kOutputStride));
      }
      for (auto &run : runs) run.wait();
      if (options.transfer_every_iteration) {
        for (auto &context : cores)
          context->output_bo.sync(XCL_BO_SYNC_BO_FROM_DEVICE,
                                  output_allocation, 0);
      }
      const auto end = std::chrono::steady_clock::now();
      launch_us.push_back(
          std::chrono::duration<double, std::micro>(end - begin).count());
    }
    if (!options.transfer_every_iteration) {
      for (auto &context : cores)
        context->output_bo.sync(XCL_BO_SYNC_BO_FROM_DEVICE,
                                output_allocation, 0);
    }

    std::vector<std::uint64_t> wall_cycles;
    wall_cycles.reserve(options.cores);
    std::uint64_t compressed_bytes_total = 0;
    for (std::uint32_t core = 0; core < options.cores; ++core) {
      Status last{};
      for (std::uint32_t frame = 0; frame < options.frames; ++frame) {
        const std::uint8_t *frame_base =
            cores[core]->output + std::size_t(frame) * kOutputStride;
        const Status status = parse_status(frame_base);
        if (status.magic != kStatusMagic || status.version != kStatusVersion ||
            !status.success || status.error ||
            status.accepted_values != options.values ||
            !status.compressed_bytes ||
            status.compressed_bytes > options.output_capacity)
          throw std::runtime_error("invalid status for core " +
                                   std::to_string(core) + " frame " +
                                   std::to_string(frame));
        if (!expected.empty()) {
          if (status.compressed_bytes != expected.size())
            throw std::runtime_error("compressed size mismatch at core " +
                                     std::to_string(core) + " frame " +
                                     std::to_string(frame));
          const auto mismatch = std::mismatch(
              expected.begin(), expected.end(), frame_base + kStatusBytes);
          if (mismatch.first != expected.end())
            throw std::runtime_error("payload mismatch at core " +
                                     std::to_string(core) + " frame " +
                                     std::to_string(frame) + " byte " +
                                     std::to_string(mismatch.first - expected.begin()));
        }
        last = status;
      }
      if (!last.wall_cycles)
        throw std::runtime_error("zero batch cycle count for core " +
                                 std::to_string(core));
      wall_cycles.push_back(last.wall_cycles);
      compressed_bytes_total += last.compressed_bytes;
      if (!options.dump_prefix.empty()) {
        const Status first = parse_status(cores[core]->output);
        write_file(options.dump_prefix + ".core" + std::to_string(core) +
                       ".fsz2",
                   cores[core]->output + kStatusBytes,
                   static_cast<std::size_t>(first.compressed_bytes));
      }
    }

    const double launch_mean =
        std::accumulate(launch_us.begin(), launch_us.end(), 0.0) /
        double(launch_us.size());
    const auto minmax_cycles =
        std::minmax_element(wall_cycles.begin(), wall_cycles.end());
    const double total_values = double(options.values) * options.frames * options.cores;
    const double total_bytes = double(input.size()) * options.frames * options.cores;
    const double hardware_seconds =
        double(*minmax_cycles.second) / (double(options.clock_mhz) * 1.0e6);
    const double aggregate_values_per_cycle =
        total_values / double(*minmax_cycles.second);
    const double hardware_gbps = total_bytes / hardware_seconds / 1.0e9;
    const double host_gbps = total_bytes / (launch_mean * 1.0e-6) / 1.0e9;
    const double ratio = double(input.size()) * options.cores /
                         double(compressed_bytes_total);
    std::ostringstream cycles_text;
    for (std::size_t i = 0; i < wall_cycles.size(); ++i) {
      if (i) cycles_text << ',';
      cycles_text << wall_cycles[i];
    }

    std::cout << std::fixed << std::setprecision(3)
              << "PASS cores=" << options.cores
              << " frames_per_core=" << options.frames
              << " values_per_frame=" << options.values
              << " error_bound_bits=0x" << std::hex << std::setw(8)
              << std::setfill('0') << options.error_bound_bits << std::dec
              << std::setfill(' ')
              << " compressed_bytes_per_frame="
              << (compressed_bytes_total / options.cores)
              << " core_wall_cycles=" << cycles_text.str()
              << " min_wall_cycles=" << *minmax_cycles.first
              << " max_wall_cycles=" << *minmax_cycles.second
              << " clock_mhz=" << options.clock_mhz
              << " aggregate_values_per_cycle=" << aggregate_values_per_cycle
              << " aggregate_kernel_input_GBps=" << hardware_gbps
              << " compression_ratio=" << ratio
              << " host_time_us_avg=" << launch_mean
              << " host_time_us_p50=" << percentile(launch_us, 0.50)
              << " host_time_us_p95=" << percentile(launch_us, 0.95)
              << " host_time_us_p99=" << percentile(launch_us, 0.99)
              << " aggregate_host_input_GBps=" << host_gbps
              << " iterations=" << options.iterations
              << " transfer_in_timing="
              << (options.transfer_every_iteration ? 1 : 0) << '\n';
    return 0;
  } catch (const std::exception &error) {
    std::cerr << "FAIL " << error.what() << '\n';
    return 1;
  }
}
