#include "VFlowSZKernel.h"
#include "verilated.h"

#include <algorithm>
#include <cstdint>
#include <cstdlib>
#include <deque>
#include <fstream>
#include <iostream>
#include <random>
#include <stdexcept>
#include <string>
#include <vector>

static constexpr uint64_t kEvenBase = 0x100000;
static constexpr uint64_t kOddBase = 0x200000;
static constexpr uint64_t kOutputBase = 0x400000;
static constexpr size_t kStatusBytes = 256;
static constexpr size_t kOutputStride = 131072;

static std::vector<uint8_t> load(const char *path) {
  std::ifstream in(path, std::ios::binary);
  if (!in) throw std::runtime_error(std::string("cannot open ") + path);
  return {std::istreambuf_iterator<char>(in), std::istreambuf_iterator<char>()};
}

static uint32_t le32(const std::vector<uint8_t> &bytes, size_t at) {
  return uint32_t(bytes.at(at)) | (uint32_t(bytes.at(at + 1)) << 8) |
         (uint32_t(bytes.at(at + 2)) << 16) |
         (uint32_t(bytes.at(at + 3)) << 24);
}

static uint64_t le64(const std::vector<uint8_t> &bytes, size_t at) {
  return uint64_t(le32(bytes, at)) | (uint64_t(le32(bytes, at + 4)) << 32);
}

static size_t round_up_4096(size_t value) {
  return std::max<size_t>(4096, (value + 4095) & ~size_t(4095));
}

static void tick(VFlowSZKernel &dut) {
  dut.ap_clk = 1;
  dut.eval();
  dut.ap_clk = 0;
  dut.eval();
}

static void write_reg(VFlowSZKernel &dut, uint16_t address,
                      uint32_t data, bool address_first) {
  dut.s_axi_control_awaddr = address;
  dut.s_axi_control_wdata = data;
  dut.s_axi_control_wstrb = 0xf;
  dut.s_axi_control_awvalid = address_first;
  dut.s_axi_control_wvalid = !address_first;
  dut.s_axi_control_bready = 1;
  bool aw_done = false, w_done = false;
  for (unsigned cycle = 0; cycle < 40; ++cycle) {
    dut.eval();
    const bool aw_fire = dut.s_axi_control_awvalid && dut.s_axi_control_awready;
    const bool w_fire = dut.s_axi_control_wvalid && dut.s_axi_control_wready;
    const bool b_seen = dut.s_axi_control_bvalid;
    tick(dut);
    if (aw_fire) { aw_done = true; dut.s_axi_control_awvalid = 0; }
    if (w_fire) { w_done = true; dut.s_axi_control_wvalid = 0; }
    if (b_seen) return;
    if (aw_done && !w_done) dut.s_axi_control_wvalid = 1;
    if (w_done && !aw_done) dut.s_axi_control_awvalid = 1;
  }
  throw std::runtime_error("AXI-Lite write timed out");
}

static uint32_t read_reg(VFlowSZKernel &dut, uint16_t address) {
  dut.s_axi_control_araddr = address;
  dut.s_axi_control_arvalid = 1;
  dut.s_axi_control_rready = 1;
  for (unsigned cycle = 0; cycle < 40; ++cycle) {
    dut.eval();
    const bool ar_fire = dut.s_axi_control_arvalid && dut.s_axi_control_arready;
    const bool r_seen = dut.s_axi_control_rvalid;
    if (r_seen) {
      const uint32_t result = dut.s_axi_control_rdata;
      tick(dut);
      dut.s_axi_control_arvalid = 0;
      return result;
    }
    tick(dut);
    if (ar_fire) dut.s_axi_control_arvalid = 0;
  }
  throw std::runtime_error("AXI-Lite read timed out");
}

static void drive_wide(VlWide<16> &port, const std::vector<uint8_t> &memory,
                       uint64_t base, uint64_t address) {
  if (address < base || address - base + 64 > memory.size())
    throw std::runtime_error("kernel read outside packed input allocation");
  const size_t offset = address - base;
  for (unsigned word = 0; word < 16; ++word) {
    uint32_t value = 0;
    for (unsigned byte = 0; byte < 4; ++byte)
      value |= uint32_t(memory[offset + word * 4 + byte]) << (8 * byte);
    port[word] = value;
  }
}

struct ReadBurst {
  uint64_t address;
  unsigned beats;
  unsigned position;
};

struct ReadModel {
  std::deque<ReadBurst> bursts;
  bool valid_held = false;
  unsigned max_outstanding = 0;
};

int main(int argc, char **argv) {
  try {
    if (argc != 4 && argc != 5)
      throw std::runtime_error(
          "usage: kernel_tb input.f32 expected.fsz2 error_bound_bits [frames]");
    const auto input = load(argv[1]);
    const auto expected = load(argv[2]);
    if (input.empty() || input.size() % 4 || expected.empty())
      throw std::runtime_error("invalid fixture length");
    const uint32_t values = input.size() / 4;
    const uint32_t eb_bits = std::stoul(argv[3], nullptr, 16);
    const uint32_t frames = argc == 5 ? std::stoul(argv[4]) : 4;
    if (!frames) throw std::runtime_error("frame count must be nonzero");
    const bool ideal = std::getenv("FLOWSZ_SIM_IDEAL") != nullptr;
    const size_t beats = (input.size() + 63) / 64;
    const size_t lane_beats = (beats + 1) / 2;
    const size_t lane_stride = round_up_4096(lane_beats * 64);
    std::vector<uint8_t> even(lane_stride * frames, 0);
    std::vector<uint8_t> odd(lane_stride * frames, 0);
    for (uint32_t frame = 0; frame < frames; ++frame) {
      for (size_t beat = 0; beat < beats; ++beat) {
        auto &lane = (beat & 1) ? odd : even;
        const size_t destination = frame * lane_stride + (beat / 2) * 64;
        const size_t source = beat * 64;
        const size_t count = std::min<size_t>(64, input.size() - source);
        std::copy_n(input.begin() + source, count, lane.begin() + destination);
      }
    }
    std::vector<uint8_t> output(kOutputStride * frames, 0xa5);
    std::mt19937 rng(0xf520350u ^ values);

    VFlowSZKernel dut;
    dut.ap_clk = 0;
    dut.ap_rst_n = 0;
    dut.s_axi_control_awvalid = 0;
    dut.s_axi_control_wvalid = 0;
    dut.s_axi_control_bready = 0;
    dut.s_axi_control_arvalid = 0;
    dut.s_axi_control_rready = 0;
    dut.m_axi_input_even_arready = 0;
    dut.m_axi_input_even_rvalid = 0;
    dut.m_axi_input_even_rresp = 0;
    dut.m_axi_input_even_rlast = 0;
    dut.m_axi_input_odd_arready = 0;
    dut.m_axi_input_odd_rvalid = 0;
    dut.m_axi_input_odd_rresp = 0;
    dut.m_axi_input_odd_rlast = 0;
    dut.m_axi_output_awready = 0;
    dut.m_axi_output_wready = 0;
    dut.m_axi_output_bvalid = 0;
    dut.m_axi_output_bresp = 0;
    tick(dut);
    tick(dut);
    dut.ap_rst_n = 1;
    tick(dut);

    write_reg(dut, 0x10, uint32_t(kEvenBase), true);
    write_reg(dut, 0x14, uint32_t(kEvenBase >> 32), false);
    write_reg(dut, 0x18, uint32_t(kOddBase), false);
    write_reg(dut, 0x1c, uint32_t(kOddBase >> 32), true);
    write_reg(dut, 0x20, uint32_t(kOutputBase), true);
    write_reg(dut, 0x24, uint32_t(kOutputBase >> 32), false);
    write_reg(dut, 0x28, values, true);
    write_reg(dut, 0x2c, eb_bits, false);
    write_reg(dut, 0x30, expected.size(), true);
    write_reg(dut, 0x34, 0, false);
    write_reg(dut, 0x38, frames, true);
    write_reg(dut, 0x40, lane_stride, false);
    write_reg(dut, 0x44, 0, true);
    write_reg(dut, 0x48, kOutputStride, true);
    write_reg(dut, 0x4c, 0, false);
    write_reg(dut, 0x00, 1, true);

    ReadModel even_model, odd_model;
    bool aw_seen = false, write_done = false;
    uint64_t write_address = 0;
    unsigned write_beats = 0, write_position = 0;
    int b_delay = -1;
    bool bvalid_held = false;
    unsigned status_beats = 0;
    uint64_t quiet_start = 0;
    const unsigned expected_status_beats = frames * 3 + 3;

    for (uint64_t cycle = 0; cycle < 1200000; ++cycle) {
      dut.m_axi_input_even_arready =
          even_model.bursts.size() < 2 && (ideal || rng() % 5 != 0);
      dut.m_axi_input_odd_arready =
          odd_model.bursts.size() < 2 && (ideal || rng() % 5 != 0);
      if (!even_model.bursts.empty() && !even_model.valid_held &&
          (ideal || rng() % 4 != 0))
        even_model.valid_held = true;
      if (!odd_model.bursts.empty() && !odd_model.valid_held &&
          (ideal || rng() % 4 != 0))
        odd_model.valid_held = true;
      dut.m_axi_input_even_rvalid = even_model.valid_held;
      dut.m_axi_input_even_rresp = 0;
      dut.m_axi_input_even_rlast = !even_model.bursts.empty() &&
          even_model.bursts.front().position + 1 == even_model.bursts.front().beats;
      if (!even_model.bursts.empty())
        drive_wide(dut.m_axi_input_even_rdata, even, kEvenBase,
                   even_model.bursts.front().address +
                       uint64_t(even_model.bursts.front().position) * 64);
      dut.m_axi_input_odd_rvalid = odd_model.valid_held;
      dut.m_axi_input_odd_rresp = 0;
      dut.m_axi_input_odd_rlast = !odd_model.bursts.empty() &&
          odd_model.bursts.front().position + 1 == odd_model.bursts.front().beats;
      if (!odd_model.bursts.empty())
        drive_wide(dut.m_axi_input_odd_rdata, odd, kOddBase,
                   odd_model.bursts.front().address +
                       uint64_t(odd_model.bursts.front().position) * 64);

      dut.m_axi_output_awready = !aw_seen && (ideal || rng() % 4 != 0);
      dut.m_axi_output_wready = aw_seen && !write_done &&
                               (ideal || rng() % 3 != 0);
      if (!bvalid_held && b_delay == 0) bvalid_held = true;
      dut.m_axi_output_bvalid = bvalid_held;
      dut.m_axi_output_bresp = 0;
      dut.eval();

      const bool even_ar_fire = dut.m_axi_input_even_arvalid &&
                                dut.m_axi_input_even_arready;
      const bool odd_ar_fire = dut.m_axi_input_odd_arvalid &&
                               dut.m_axi_input_odd_arready;
      const bool even_r_fire = dut.m_axi_input_even_rvalid &&
                               dut.m_axi_input_even_rready;
      const bool odd_r_fire = dut.m_axi_input_odd_rvalid &&
                              dut.m_axi_input_odd_rready;
      const bool aw_fire = dut.m_axi_output_awvalid && dut.m_axi_output_awready;
      const bool w_fire = dut.m_axi_output_wvalid && dut.m_axi_output_wready;
      const bool b_fire = dut.m_axi_output_bvalid && dut.m_axi_output_bready;

      auto accept_ar = [](ReadModel &model, uint64_t address,
                          unsigned len, unsigned size, unsigned burst) {
        if (model.bursts.size() >= 2 || size != 6 || burst != 1 || len >= 64)
          throw std::runtime_error("invalid input AXI burst");
        const unsigned count = len + 1;
        if (((address & 0xfffull) + uint64_t(count) * 64) > 4096)
          throw std::runtime_error("input AXI burst crossed 4 KiB");
        model.bursts.push_back({address, count, 0});
        model.max_outstanding =
            std::max(model.max_outstanding, unsigned(model.bursts.size()));
      };
      if (even_ar_fire)
        accept_ar(even_model, dut.m_axi_input_even_araddr,
                  dut.m_axi_input_even_arlen, dut.m_axi_input_even_arsize,
                  dut.m_axi_input_even_arburst);
      if (odd_ar_fire)
        accept_ar(odd_model, dut.m_axi_input_odd_araddr,
                  dut.m_axi_input_odd_arlen, dut.m_axi_input_odd_arsize,
                  dut.m_axi_input_odd_arburst);

      if (aw_fire) {
        const unsigned count = unsigned(dut.m_axi_output_awlen) + 1;
        if (aw_seen || count > 64 || dut.m_axi_output_awsize != 6 ||
            dut.m_axi_output_awburst != 1 ||
            ((dut.m_axi_output_awaddr & 0xfffull) + uint64_t(count) * 64 > 4096))
          throw std::runtime_error("invalid output AXI address");
        aw_seen = true;
        write_address = dut.m_axi_output_awaddr;
        write_beats = count;
        write_position = 0;
        write_done = false;
      }
      if (w_fire) {
        const bool expected_last = write_position + 1 == write_beats;
        if (!aw_seen || dut.m_axi_output_wlast != expected_last)
          throw std::runtime_error("invalid output AXI data");
        const uint64_t address = write_address + uint64_t(write_position) * 64;
        if (address < kOutputBase || address - kOutputBase + 64 > output.size())
          throw std::runtime_error("output AXI beat outside allocation");
        const size_t offset = address - kOutputBase;
        for (unsigned byte = 0; byte < 64; ++byte)
          if ((dut.m_axi_output_wstrb >> byte) & 1ull)
            output[offset + byte] = uint8_t(
                dut.m_axi_output_wdata[byte / 4] >> (8 * (byte % 4)));
        if ((offset % kOutputStride) < 192) ++status_beats;
        ++write_position;
        if (expected_last) write_done = true;
      }
      if (b_fire) {
        if (!aw_seen || !write_done)
          throw std::runtime_error("invalid output AXI completion");
        aw_seen = false;
        write_done = false;
        bvalid_held = false;
        b_delay = -1;
      }

      tick(dut);

      auto retire_r = [](ReadModel &model) {
        model.valid_held = false;
        if (model.bursts.empty())
          throw std::runtime_error("input AXI data without request");
        ++model.bursts.front().position;
        if (model.bursts.front().position == model.bursts.front().beats)
          model.bursts.pop_front();
      };
      if (even_r_fire) retire_r(even_model);
      if (odd_r_fire) retire_r(odd_model);
      if (aw_seen && write_done && b_delay < 0)
        b_delay = ideal ? 1 : 1 + int(rng() % 4);
      if (b_delay > 0) --b_delay;

      if (status_beats == expected_status_beats && !bvalid_held && !aw_seen) {
        if (!quiet_start) quiet_start = cycle;
        if (cycle > quiet_start + 16) break;
      }
      if (cycle == 1199999) throw std::runtime_error("kernel timed out");
    }

    for (uint32_t frame = 0; frame < frames; ++frame) {
      const size_t base = frame * kOutputStride;
      if (le32(output, base) != 0x555a5346 || le32(output, base + 4) != 2 ||
          le32(output, base + 8) != 1 || le32(output, base + 12) != 0 ||
          le64(output, base + 16) != expected.size() ||
          le32(output, base + 24) != values)
        throw std::runtime_error("frame status header mismatch at frame " +
                                 std::to_string(frame));
      const auto mismatch = std::mismatch(
          expected.begin(), expected.end(), output.begin() + base + kStatusBytes);
      if (mismatch.first != expected.end())
        throw std::runtime_error("FSZ2 payload mismatch at frame " +
                                 std::to_string(frame) + " byte " +
                                 std::to_string(mismatch.first - expected.begin()));
    }

    const uint32_t control = read_reg(dut, 0x00);
    if (!(control & 2) || !(control & 4) || (control & 1))
      throw std::runtime_error("kernel completion control mismatch");
    if (read_reg(dut, 0x50) != 1 || read_reg(dut, 0x58) != frames)
      throw std::runtime_error("batch result register mismatch");
    const uint64_t batch_cycles = uint64_t(read_reg(dut, 0x60)) |
                                  (uint64_t(read_reg(dut, 0x64)) << 32);
    if (!batch_cycles) throw std::runtime_error("zero batch cycle count");

    std::cout << "PASS frames=" << frames << " values_per_frame=" << values
              << " bytes_per_frame=" << expected.size()
              << " batch_cycles=" << batch_cycles
              << " last_core_cycles="
              << le64(output, (frames - 1) * kOutputStride + 40)
              << " last_input_cycles="
              << le64(output, (frames - 1) * kOutputStride + 56)
              << " values_per_cycle="
              << (double(values) * frames / double(batch_cycles))
              << " read_outstanding_even=" << even_model.max_outstanding
              << " read_outstanding_odd=" << odd_model.max_outstanding << '\n';
    return 0;
  } catch (const std::exception &e) {
    std::cerr << "FAIL " << e.what() << '\n';
    return 1;
  }
}
