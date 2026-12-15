#include "VFlowSZAxiReadEngine.h"
#include "verilated.h"

#include <algorithm>
#include <array>
#include <cstdint>
#include <deque>
#include <iostream>
#include <random>
#include <stdexcept>
#include <vector>

static void tick(VFlowSZAxiReadEngine &dut) {
  dut.clk = 1;
  dut.eval();
  dut.clk = 0;
  dut.eval();
}

static void drive_beat(VFlowSZAxiReadEngine &dut,
                       const std::vector<uint32_t> &values, size_t first) {
  for (unsigned lane = 0; lane < 16; ++lane)
    dut.m_axi_rdata[lane] = first + lane < values.size() ? values[first + lane] : 0;
}

static void run_case(VFlowSZAxiReadEngine &dut, unsigned count,
                     uint64_t base, bool inject_error) {
  std::mt19937 rng(0x2802023u ^ count);
  std::vector<uint32_t> values(count);
  for (unsigned i = 0; i < count; ++i) values[i] = rng();

  dut.input_base = base;
  dut.value_count = count;
  dut.start = 1;
  tick(dut);
  dut.start = 0;

  struct Burst {
    uint64_t address;
    unsigned beats;
    unsigned position;
  };
  std::deque<Burst> bursts;
  size_t consumed = 0;
  bool error_sent = false;
  unsigned max_outstanding = 0;

  for (unsigned cycle = 0; cycle < 100000; ++cycle) {
    dut.m_axi_arready = bursts.size() < 2 && (rng() % 4 != 0);
    dut.out_ready = rng() % 5 != 0;
    dut.m_axi_rvalid = !bursts.empty() && (rng() % 4 != 0);
    dut.m_axi_rresp = inject_error && !error_sent && consumed >= 16 ? 2 : 0;
    dut.m_axi_rlast = !bursts.empty() &&
                      bursts.front().position + 1 == bursts.front().beats;
    if (!bursts.empty()) drive_beat(dut, values, consumed);
    dut.eval();

    const bool ar_fire = dut.m_axi_arvalid && dut.m_axi_arready;
    const bool r_fire = dut.m_axi_rvalid && dut.m_axi_rready;
    const bool out_fire = dut.out_valid && dut.out_ready;

    if (ar_fire) {
      if (bursts.size() >= 2 || (dut.m_axi_araddr & 63) || dut.m_axi_arsize != 6 ||
          dut.m_axi_arburst != 1 || dut.m_axi_arlen >= 64)
        throw std::runtime_error("invalid AXI read address request");
      const uint64_t burst_addr = dut.m_axi_araddr;
      const unsigned burst_beats = unsigned(dut.m_axi_arlen) + 1;
      if ((burst_addr & ~4095ull) !=
          ((burst_addr + uint64_t(burst_beats) * 64 - 1) & ~4095ull))
        throw std::runtime_error("read burst crossed 4 KiB boundary");
      bursts.push_back({burst_addr, burst_beats, 0});
      max_outstanding = std::max(max_outstanding, unsigned(bursts.size()));
    }

    if (out_fire) {
      const unsigned remaining = count - consumed;
      const unsigned valid = std::min(16u, remaining);
      const uint16_t keep = valid == 16 ? 0xffffu : uint16_t((1u << valid) - 1u);
      if (dut.out_keep != keep || bool(dut.out_last) != (remaining <= 16))
        throw std::runtime_error("input keep/last mismatch");
      for (unsigned lane = 0; lane < valid; ++lane)
        if (dut.out_data[lane] != values[consumed + lane])
          throw std::runtime_error("input data mismatch");
      consumed += valid;
    }

    if (r_fire) {
      if (dut.m_axi_rresp != 0) {
        error_sent = true;
      } else if (!out_fire && !error_sent) {
        throw std::runtime_error("correct AXI response was not forwarded");
      }
      if (bursts.empty()) throw std::runtime_error("read data without request");
      ++bursts.front().position;
      if (bursts.front().position == bursts.front().beats) bursts.pop_front();
    }

    tick(dut);
    if (dut.done) {
      if (bool(dut.read_error) != inject_error)
        throw std::runtime_error("read error status mismatch");
      if (!inject_error && consumed != count)
        throw std::runtime_error("reader completed before all values");
      if (dut.busy) throw std::runtime_error("reader done while busy");
      std::cout << "PASS values=" << count << " cycles=" << cycle + 1
                << " max_outstanding=" << max_outstanding
                << " error=" << inject_error << '\n';
      return;
    }
  }
  throw std::runtime_error("AXI read engine timed out");
}

int main() {
  try {
    VFlowSZAxiReadEngine dut;
    dut.clk = 0;
    dut.rst = 1;
    dut.start = 0;
    dut.clear_error = 0;
    dut.m_axi_arready = 0;
    dut.m_axi_rvalid = 0;
    dut.out_ready = 0;
    tick(dut);
    tick(dut);
    dut.rst = 0;

    run_case(dut, 1, 0x1000, false);
    run_case(dut, 16, 0x2000, false);
    run_case(dut, 17, 0x2fc0, false);
    run_case(dut, 511, 0x3f80, false);
    run_case(dut, 1024, 0x8000, false);
    run_case(dut, 2048, 0x20000, false);
    run_case(dut, 64, 0x10000, true);

    dut.clear_error = 1;
    tick(dut);
    dut.clear_error = 0;
    dut.eval();
    if (dut.read_error) throw std::runtime_error("clear_error failed");
    std::cout << "PASS clear_error\n";
    return 0;
  } catch (const std::exception &e) {
    std::cerr << "FAIL " << e.what() << '\n';
    return 1;
  }
}
