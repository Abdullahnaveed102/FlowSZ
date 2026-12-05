#include <xrt/xrt_bo.h>
#include <xrt/xrt_device.h>
#include <xrt/xrt_kernel.h>

#include <algorithm>
#include <chrono>
#include <cstdint>
#include <cstring>
#include <filesystem>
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

#include "flowsz_decoder.hpp"

namespace {

constexpr std::size_t kStatusBytes = 256;
constexpr std::size_t kOutputStride = 131072;
constexpr std::size_t kMaxPayloadBytes = kOutputStride - kStatusBytes;
constexpr std::uint32_t kStatusMagic = 0x555a5346;
constexpr std::uint32_t kStatusVersion = 2;
constexpr std::size_t kTileValues = 256;
constexpr std::size_t kFrameHeaderBytes = 24;
constexpr std::size_t kWorstCaseTileBytes = 1036;

constexpr std::uint64_t worst_case_stream_bytes(std::uint64_t values) {
  return kFrameHeaderBytes +
         kWorstCaseTileBytes * ((values + kTileValues - 1) / kTileValues);
}

struct Options {
  std::string xclbin;
  std::string input;
  std::string dump_samples;
  bool verify_all = false;
  std::uint32_t cores = 0;
  std::uint32_t values_per_frame = 30720;
  std::uint32_t error_bound_bits = 0;
  std::uint32_t clock_mhz = 0;
  std::uint32_t frames_per_core = 64;
  std::uint32_t iterations = 1;
  std::uint32_t device_index = 0;
  std::uint64_t output_capacity = kMaxPayloadBytes;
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
      << "usage: " << program << " --xclbin FILE --input FIELD.f32 --cores N\n"
      << "       --error-bound-bits HEX --clock-mhz N [options]\n\n"
      << "options:\n"
      << "  --values-per-frame N   fixed frame size (default 30720)\n"
      << "  --frames-per-core N    maximum batch depth (default 64)\n"
      << "  --iterations N         complete field passes (default 1)\n"
      << "  --output-capacity N    payload bytes/frame (default 130816)\n"
      << "  --device N             XRT device index (default 0)\n"
      << "  --dump-samples DIR     dump one source/payload pair per batch\n"
      << "  --verify-all           decode/check every first-pass hardware frame\n";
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
  return value;
}

Options parse_options(int argc, char **argv) {
  Options options;
  for (int index = 1; index < argc; ++index) {
    const std::string key = argv[index];
    if (key == "--help" || key == "-h") usage(argv[0]);
    if (key == "--verify-all") {
      options.verify_all = true;
      continue;
    }
    if (index + 1 >= argc) usage(argv[0], "missing value after " + key);
    const std::string value = argv[++index];
    if (key == "--xclbin") options.xclbin = value;
    else if (key == "--input") options.input = value;
    else if (key == "--cores") options.cores = parse_unsigned(value, key.c_str());
    else if (key == "--values-per-frame")
      options.values_per_frame = parse_unsigned(value, key.c_str());
    else if (key == "--error-bound-bits")
      options.error_bound_bits = parse_unsigned(value, key.c_str());
    else if (key == "--clock-mhz")
      options.clock_mhz = parse_unsigned(value, key.c_str());
    else if (key == "--frames-per-core")
      options.frames_per_core = parse_unsigned(value, key.c_str());
    else if (key == "--iterations")
      options.iterations = parse_unsigned(value, key.c_str());
    else if (key == "--output-capacity")
      options.output_capacity = parse_unsigned(value, key.c_str());
    else if (key == "--device")
      options.device_index = parse_unsigned(value, key.c_str());
    else if (key == "--dump-samples") options.dump_samples = value;
    else usage(argv[0], "unknown option: " + key);
  }
  if (options.xclbin.empty() || options.input.empty() || !options.cores ||
      !options.values_per_frame || !options.clock_mhz ||
      !options.frames_per_core || !options.iterations)
    usage(argv[0], "missing a required nonzero option");
  if (options.cores != 1 && options.cores != 2 && options.cores != 4 &&
      options.cores != 8)
    usage(argv[0], "cores must be 1, 2, 4, or 8");
  if (options.values_per_frame % 256)
    usage(argv[0], "values-per-frame must be a multiple of 256");
  if (options.output_capacity > kMaxPayloadBytes)
    usage(argv[0], "output capacity exceeds the hardware frame limit");
  if (worst_case_stream_bytes(options.values_per_frame) >
      options.output_capacity)
    usage(argv[0], "output capacity does not guarantee the requested frame size");
  return options;
}

std::vector<std::uint8_t> read_file(const std::string &path) {
  std::ifstream file(path, std::ios::binary | std::ios::ate);
  if (!file) throw std::runtime_error("cannot open " + path);
  const auto end = file.tellg();
  if (end <= 0) throw std::runtime_error("input field is empty");
  std::vector<std::uint8_t> bytes(static_cast<std::size_t>(end));
  file.seekg(0);
  file.read(reinterpret_cast<char *>(bytes.data()),
            static_cast<std::streamsize>(bytes.size()));
  if (!file) throw std::runtime_error("cannot read " + path);
  if (bytes.size() % 4)
    throw std::runtime_error("input is not an integral number of float32 values");
  return bytes;
}

void write_file(const std::filesystem::path &path, const std::uint8_t *data,
                std::size_t size) {
  std::ofstream file(path, std::ios::binary);
  if (!file) throw std::runtime_error("cannot create " + path.string());
  file.write(reinterpret_cast<const char *>(data),
             static_cast<std::streamsize>(size));
  if (!file) throw std::runtime_error("cannot write " + path.string());
}

std::size_t checked_multiply(std::size_t first, std::size_t second) {
  if (second && first > std::numeric_limits<std::size_t>::max() / second)
    throw std::runtime_error("allocation size overflow");
  return first * second;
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

struct Totals {
  std::uint64_t input_bytes = 0;
  std::uint64_t compressed_bytes = 0;
  std::uint64_t hardware_cycles = 0;
  std::uint64_t valid_frames = 0;
  std::uint64_t launched_frames = 0;
  double resident_seconds = 0.0;
  double transfer_seconds = 0.0;
  double verification_seconds = 0.0;
  flowsz::VerificationMetrics verification;
};

struct SampleRecord {
  std::uint64_t source_offset_values;
  std::uint32_t values;
  std::filesystem::path input_path;
  std::filesystem::path payload_path;
  std::uint64_t compressed_bytes;
};

void validate_status(const Status &status, std::uint32_t values,
                     std::uint64_t output_capacity, std::uint32_t core,
                     std::uint32_t frame) {
  if (status.magic != kStatusMagic || status.version != kStatusVersion ||
      !status.success || status.error || status.accepted_values != values ||
      !status.compressed_bytes || status.compressed_bytes > output_capacity) {
    std::ostringstream message;
    message << "invalid status core=" << core << " frame=" << frame
            << " success=" << status.success << " error=" << status.error
            << " accepted=" << status.accepted_values
            << " compressed=" << status.compressed_bytes;
    throw std::runtime_error(message.str());
  }
}

}  // namespace

int main(int argc, char **argv) {
  try {
    const Options options = parse_options(argc, argv);
    const auto input = read_file(options.input);
    const std::uint64_t total_values = input.size() / 4;
    const std::uint64_t full_frames = total_values / options.values_per_frame;
    const std::uint32_t tail_values =
        static_cast<std::uint32_t>(total_values % options.values_per_frame);
    const std::size_t frame_bytes = std::size_t(options.values_per_frame) * 4;
    const std::size_t beats = (frame_bytes + 63) / 64;
    const std::size_t lane_beats = (beats + 1) / 2;
    const std::size_t lane_stride = round_up_4096(lane_beats * 64);
    const std::size_t lane_allocation =
        checked_multiply(lane_stride, options.frames_per_core);
    const std::size_t output_allocation =
        checked_multiply(kOutputStride, options.frames_per_core);

    xrt::device device(options.device_index);
    const auto uuid = device.load_xclbin(options.xclbin);
    std::vector<std::unique_ptr<CoreContext>> cores;
    for (std::uint32_t core = 0; core < options.cores; ++core) {
      cores.emplace_back(std::make_unique<CoreContext>(
          device, uuid, "FlowSZKernel_" + std::to_string(core + 1),
          lane_allocation, output_allocation));
    }

    std::filesystem::path sample_dir;
    if (!options.dump_samples.empty()) {
      sample_dir = options.dump_samples;
      if (std::filesystem::exists(sample_dir))
        throw std::runtime_error("sample output already exists: " + sample_dir.string());
      std::filesystem::create_directories(sample_dir);
    }
    std::vector<SampleRecord> samples;
    Totals totals;
    const auto campaign_begin = std::chrono::steady_clock::now();

    auto run_batch = [&](std::uint64_t first_frame, std::uint32_t valid_frames,
                         std::uint32_t frames_per_core, std::uint32_t values,
                         std::uint64_t tail_offset_values, bool is_tail,
                         std::uint32_t iteration) {
      const std::size_t bytes_per_source_frame = std::size_t(values) * 4;
      const std::size_t active_beats = (bytes_per_source_frame + 63) / 64;
      const std::size_t active_lane_bytes = lane_stride * frames_per_core;
      const std::size_t active_output_bytes = kOutputStride * frames_per_core;
      for (std::uint32_t core = 0; core < options.cores; ++core) {
        auto &context = *cores[core];
        std::fill(context.even, context.even + active_lane_bytes, 0);
        std::fill(context.odd, context.odd + active_lane_bytes, 0);
        std::fill(context.output, context.output + active_output_bytes, 0);
        for (std::uint32_t local_frame = 0; local_frame < frames_per_core;
             ++local_frame) {
          const std::uint32_t batch_frame = local_frame * options.cores + core;
          if (batch_frame >= valid_frames) continue;
          const std::uint64_t source_offset = is_tail
              ? tail_offset_values * 4
              : (first_frame + batch_frame) * frame_bytes;
          for (std::size_t beat = 0; beat < active_beats; ++beat) {
            std::uint8_t *lane = (beat & 1) ? context.odd : context.even;
            const std::size_t destination =
                std::size_t(local_frame) * lane_stride + (beat / 2) * 64;
            const std::size_t source = source_offset + beat * 64;
            const std::size_t count = std::min<std::size_t>(
                64, bytes_per_source_frame - beat * 64);
            std::copy_n(input.data() + source, count, lane + destination);
          }
        }
      }

      const auto transfer_begin = std::chrono::steady_clock::now();
      for (auto &context : cores) {
        context->even_bo.sync(XCL_BO_SYNC_BO_TO_DEVICE, active_lane_bytes, 0);
        context->odd_bo.sync(XCL_BO_SYNC_BO_TO_DEVICE, active_lane_bytes, 0);
      }
      const auto resident_begin = std::chrono::steady_clock::now();
      std::vector<xrt::run> runs;
      for (auto &context : cores) {
        runs.emplace_back(context->kernel(
            context->even_bo, context->odd_bo, context->output_bo, values,
            options.error_bound_bits, options.output_capacity, frames_per_core,
            lane_stride, kOutputStride));
      }
      for (auto &run : runs) run.wait();
      const auto resident_end = std::chrono::steady_clock::now();
      for (auto &context : cores)
        context->output_bo.sync(XCL_BO_SYNC_BO_FROM_DEVICE, active_output_bytes, 0);
      const auto transfer_end = std::chrono::steady_clock::now();
      totals.resident_seconds +=
          std::chrono::duration<double>(resident_end - resident_begin).count();
      totals.transfer_seconds +=
          std::chrono::duration<double>(transfer_end - transfer_begin).count();

      std::uint64_t batch_max_cycles = 0;
      // Sample one valid frame from every active CU in every batch.  The host
      // still status-checks every frame, while this gives the independent
      // software decoder coverage across CUs, fields, bounds, and batches
      // without materializing every compressed output.
      std::vector<bool> dumped(options.cores, false);
      for (std::uint32_t core = 0; core < options.cores; ++core) {
        for (std::uint32_t local_frame = 0; local_frame < frames_per_core;
             ++local_frame) {
          const std::uint32_t batch_frame = local_frame * options.cores + core;
          const auto *base = cores[core]->output +
                             std::size_t(local_frame) * kOutputStride;
          const Status status = parse_status(base);
          validate_status(status, values, options.output_capacity, core, local_frame);
          if (local_frame + 1 == frames_per_core)
            batch_max_cycles = std::max(batch_max_cycles, status.wall_cycles);
          if (batch_frame >= valid_frames || iteration != 0) continue;
          totals.compressed_bytes += status.compressed_bytes;
          const std::uint64_t offset_values = is_tail
              ? tail_offset_values
              : (first_frame + batch_frame) * options.values_per_frame;
          if (options.verify_all) {
            const auto verify_begin = std::chrono::steady_clock::now();
            flowsz::verify_frame(base + kStatusBytes, status.compressed_bytes,
                input.data() + offset_values * 4, bytes_per_source_frame,
                options.error_bound_bits, totals.verification);
            const auto verify_end = std::chrono::steady_clock::now();
            totals.verification_seconds +=
                std::chrono::duration<double>(verify_end - verify_begin).count();
          }
          if (!sample_dir.empty() && !dumped[core]) {
            const std::string stem = "sample_" + std::to_string(samples.size());
            const auto raw_path = sample_dir / (stem + ".input.f32");
            const auto payload_path = sample_dir / (stem + ".output.fsz2");
            write_file(raw_path, input.data() + offset_values * 4,
                       bytes_per_source_frame);
            write_file(payload_path, base + kStatusBytes,
                       status.compressed_bytes);
            samples.push_back({offset_values, values, raw_path.filename(),
                               payload_path.filename(), status.compressed_bytes});
            dumped[core] = true;
          }
        }
      }
      if (!batch_max_cycles) throw std::runtime_error("batch reported zero cycles");
      totals.hardware_cycles += batch_max_cycles;
      totals.valid_frames += valid_frames;
      totals.launched_frames +=
          std::uint64_t(frames_per_core) * options.cores;
      totals.input_bytes += std::uint64_t(valid_frames) * bytes_per_source_frame;
    };

    for (std::uint32_t iteration = 0; iteration < options.iterations; ++iteration) {
      std::uint64_t frame = 0;
      const std::uint32_t maximum_batch_frames =
          options.frames_per_core * options.cores;
      while (frame < full_frames) {
        const std::uint32_t valid = static_cast<std::uint32_t>(
            std::min<std::uint64_t>(maximum_batch_frames, full_frames - frame));
        const std::uint32_t depth = (valid + options.cores - 1) / options.cores;
        run_batch(frame, valid, depth, options.values_per_frame, 0, false,
                  iteration);
        frame += valid;
      }
      if (tail_values)
        run_batch(0, 1, 1, tail_values,
                  full_frames * options.values_per_frame, true, iteration);
    }
    const auto campaign_end = std::chrono::steady_clock::now();

    if (!sample_dir.empty()) {
      std::ofstream manifest(sample_dir / "samples.tsv");
      manifest << "source_offset_values\tvalues\terror_bound_bits\tinput\tpayload"
                  "\tcompressed_bytes\n";
      for (const auto &sample : samples)
        manifest << sample.source_offset_values << '\t' << sample.values << "\t0x"
                 << std::hex << std::setw(8) << std::setfill('0')
                 << options.error_bound_bits << std::dec << std::setfill(' ')
                 << '\t' << sample.input_path.string() << '\t'
                 << sample.payload_path.string() << '\t'
                 << sample.compressed_bytes << '\n';
    }

    const double hardware_seconds =
        double(totals.hardware_cycles) / (double(options.clock_mhz) * 1.0e6);
    const double total_seconds =
        std::chrono::duration<double>(campaign_end - campaign_begin).count();
    const double logical_input_bytes = double(input.size()) * options.iterations;
    if (totals.input_bytes != static_cast<std::uint64_t>(logical_input_bytes))
      throw std::runtime_error("internal accounting does not cover the full input");
    std::cout << std::fixed << std::setprecision(6)
              << "PASS dataset_input=" << options.input
              << " cores=" << options.cores
              << " clock_mhz=" << options.clock_mhz
              << " source_values=" << total_values
              << " values_per_frame=" << options.values_per_frame
              << " full_frames=" << full_frames
              << " tail_values=" << tail_values
              << " iterations=" << options.iterations
              << " valid_frames=" << totals.valid_frames
              << " launched_frames=" << totals.launched_frames
              << " compressed_bytes_first_pass=" << totals.compressed_bytes
              << " compression_ratio="
              << double(input.size()) / double(totals.compressed_bytes)
              << " hardware_cycles=" << totals.hardware_cycles
              << " aggregate_kernel_input_GBps="
              << logical_input_bytes / hardware_seconds / 1.0e9
              << " resident_host_input_GBps="
              << logical_input_bytes / totals.resident_seconds / 1.0e9
              << " transfer_inclusive_input_GBps="
              << logical_input_bytes / totals.transfer_seconds / 1.0e9
              << " campaign_input_GBps="
              << logical_input_bytes / total_seconds / 1.0e9
              << " resident_seconds=" << totals.resident_seconds
              << " transfer_seconds=" << totals.transfer_seconds
              << " campaign_seconds=" << total_seconds
              << " verify_all=" << int(options.verify_all)
              << " verified_frames=" << totals.verification.frames
              << " verified_values=" << totals.verification.values
              << " verification_violations=" << totals.verification.violations
              << " verification_max_abs_error="
              << totals.verification.max_abs_error
              << " verification_seconds=" << totals.verification_seconds << '\n';
    return 0;
  } catch (const std::exception &error) {
    std::cerr << "FAIL " << error.what() << '\n';
    return 1;
  }
}
