#ifdef BUFFERED_WRITE_ENGINE
#include "VFlowSZBufferedWriteEngine.h"
using WriterDut = VFlowSZBufferedWriteEngine;
static constexpr unsigned kMaximumBurst = 64;
#else
#include "VFlowSZAxiWriteEngine.h"
using WriterDut = VFlowSZAxiWriteEngine;
static constexpr unsigned kMaximumBurst = 2;
#endif
#include "verilated.h"

#include <algorithm>
#include <array>
#include <cstdint>
#include <deque>
#include <iostream>
#include <random>
#include <stdexcept>
#include <vector>

struct Segment {
  uint64_t address;
  uint64_t strb;
  std::array<uint8_t, 64> data;
};

struct WriteData {
  uint64_t strb;
  bool last;
  std::array<uint8_t, 64> data;
};

struct Burst {
  uint64_t address;
  unsigned beats;
  unsigned position;
};

struct Response {
  uint64_t ready_cycle;
  uint8_t response;
};

static void tick(WriterDut &dut) {
  dut.clk = 1;
  dut.eval();
  dut.clk = 0;
  dut.eval();
}

static void drive_data(WriterDut &dut, const Segment &seg) {
  dut.seg_address = seg.address;
  dut.seg_strb = seg.strb;
  for (unsigned i = 0; i < 16; ++i)
    dut.seg_data[i] = uint32_t(seg.data[4 * i]) |
                      (uint32_t(seg.data[4 * i + 1]) << 8) |
                      (uint32_t(seg.data[4 * i + 2]) << 16) |
                      (uint32_t(seg.data[4 * i + 3]) << 24);
}

static WriteData capture_w(const WriterDut &dut) {
  WriteData result{};
  result.strb = dut.m_axi_wstrb;
  result.last = dut.m_axi_wlast;
  for (unsigned b = 0; b < 64; ++b)
    result.data[b] =
        uint8_t(dut.m_axi_wdata[b / 4] >> (8 * (b % 4)));
  return result;
}

static void clear_error(WriterDut &dut) {
  if (!dut.drained) throw std::runtime_error("attempted clear while not drained");
  dut.clear_error = 1;
  tick(dut);
  dut.clear_error = 0;
  dut.eval();
  if (!dut.seg_ready || dut.write_error)
    throw std::runtime_error("clear_error did not restore idle state");
}

static void run_batch(WriterDut &dut,
                      const std::vector<Segment> &segments,
                      bool inject_error,
                      unsigned base_response_latency,
                      bool require_outstanding_limit = false) {
  constexpr uint64_t base = 0x100000;
#ifdef BUFFERED_WRITE_ENGINE
  constexpr size_t memory_bytes = 128 * 1024;
#else
  constexpr size_t memory_bytes = 4096;
#endif
  std::mt19937 rng(0x2802023u ^ unsigned(segments.size()) ^
                   base_response_latency);
  std::vector<uint8_t> expected(memory_bytes, 0), actual(memory_bytes, 0);
  for (const auto &seg : segments) {
    if (seg.address + 64 > memory_bytes)
      throw std::runtime_error("test segment outside modeled memory");
    for (unsigned b = 0; b < 64; ++b)
      if ((seg.strb >> b) & 1ull) expected[seg.address + b] = seg.data[b];
  }

  std::deque<Burst> aw_queue;
  std::deque<WriteData> w_queue;
  std::deque<Response> responses;
  unsigned sent = 0, bursts_issued = 0, beats_issued = 0;
  unsigned completed = 0, max_outstanding = 0, max_burst = 0;

  for (uint64_t cycle = 0; cycle < 100000; ++cycle) {
    dut.output_base = base;
    dut.seg_valid = sent < segments.size();
    dut.flush = sent == segments.size();
    if (dut.seg_valid) drive_data(dut, segments[sent]);

    // Exercise independent AW/W backpressure. B responses are deliberately
    // delayed to verify that many completed bursts can remain in flight.
    dut.m_axi_awready = (rng() % 5) != 0;
    dut.m_axi_wready = (rng() % 4) != 0;
    dut.m_axi_bvalid = !responses.empty() &&
                       cycle >= responses.front().ready_cycle;
    dut.m_axi_bresp = dut.m_axi_bvalid ? responses.front().response : 0;
    dut.eval();

    const bool seg_fire = dut.seg_valid && dut.seg_ready;
    const bool aw_fire = dut.m_axi_awvalid && dut.m_axi_awready;
    const bool w_fire = dut.m_axi_wvalid && dut.m_axi_wready;
    const bool b_fire = dut.m_axi_bvalid && dut.m_axi_bready;

    if (aw_fire) {
      const unsigned beats = unsigned(dut.m_axi_awlen) + 1;
      if (beats > kMaximumBurst || dut.m_axi_awsize != 6 ||
          dut.m_axi_awburst != 1 ||
          ((dut.m_axi_awaddr & 0xfffull) + uint64_t(beats) * 64 > 4096))
        throw std::runtime_error("invalid AXI AW burst");
      aw_queue.push_back({dut.m_axi_awaddr, beats, 0});
      max_burst = std::max(max_burst, beats);
    }
    if (w_fire) w_queue.push_back(capture_w(dut));
    if (b_fire) {
      if (responses.empty())
        throw std::runtime_error("writer accepted an unexpected B response");
      responses.pop_front();
      ++completed;
    }

    // AW and W are independent ordered channels. Pair each W beat with the
    // oldest burst and apply its byte strobes to the memory model.
    while (!aw_queue.empty() && !w_queue.empty()) {
      Burst &burst = aw_queue.front();
      const WriteData write = w_queue.front();
      w_queue.pop_front();
      const bool expected_last = burst.position + 1 == burst.beats;
      if (write.last != expected_last)
        throw std::runtime_error("WLAST does not match AWLEN");
      const uint64_t address = burst.address + uint64_t(burst.position) * 64;
      if (address < base || address - base + 64 > actual.size())
        throw std::runtime_error("write beat outside modeled memory");
      const size_t offset = address - base;
      for (unsigned b = 0; b < 64; ++b)
        if ((write.strb >> b) & 1ull) actual[offset + b] = write.data[b];
      ++beats_issued;
      ++burst.position;
      if (expected_last) {
        const uint8_t response = inject_error && bursts_issued == 0 ? 2 : 0;
        responses.push_back(
            {cycle + base_response_latency + (rng() % 17), response});
        aw_queue.pop_front();
        ++bursts_issued;
      }
    }

    max_outstanding = std::max(max_outstanding, unsigned(responses.size()));
    if (seg_fire) ++sent;
    tick(dut);

    if (sent == segments.size() && responses.empty() && aw_queue.empty() &&
        w_queue.empty() && completed == bursts_issued && dut.drained) {
      if (actual != expected || bool(dut.write_error) != inject_error)
        throw std::runtime_error("memory contents or final status mismatch");
      if (!inject_error && segments.size() > 64 &&
          max_burst != kMaximumBurst)
        throw std::runtime_error("writer did not merge and coalesce inputs");
      if (require_outstanding_limit && max_outstanding != 32)
        throw std::runtime_error("writer failed to reach outstanding limit");
      std::cout << "PASS inputs=" << segments.size()
                << " bursts=" << completed << " beats=" << beats_issued
                << " cycles=" << cycle + 1
                << " max_burst=" << max_burst
                << " max_outstanding=" << max_outstanding
                << " error=" << inject_error << '\n';
      dut.flush = 0;
      return;
    }
  }
  throw std::runtime_error("AXI write engine timed out");
}

static std::vector<Segment> make_segments(unsigned count) {
  std::vector<Segment> result;
  result.reserve(count);
  for (unsigned i = 0; i < count; ++i) {
    Segment seg{};
    // Two consecutive updates per cache line test same-line merging. Lines
    // then advance, wrap at each 4 KiB boundary, and form two-beat bursts.
    seg.address = uint64_t((i / 2) % 64) * 64;
    seg.strb = (i & 1) ? 0xffffffff00000000ull : 0x00000000ffffffffull;
    for (unsigned b = 0; b < 64; ++b)
      seg.data[b] = uint8_t(17 * i + 13 * b);
    result.push_back(seg);
  }
  return result;
}

static std::vector<Segment> make_sequential_segments(unsigned count) {
  std::vector<Segment> result;
  result.reserve(count);
  for (unsigned i = 0; i < count; ++i) {
    Segment seg{};
    seg.address = uint64_t(i) * 64;
    seg.strb = 0xffffffffffffffffull;
    for (unsigned b = 0; b < 64; ++b)
      seg.data[b] = uint8_t(29 * i + 7 * b);
    result.push_back(seg);
  }
  return result;
}

int main() {
  try {
    WriterDut dut;
    dut.clk = 0;
    dut.rst = 1;
    dut.clear_error = 0;
    dut.flush = 0;
    dut.seg_valid = 0;
    dut.m_axi_awready = 0;
    dut.m_axi_wready = 0;
    dut.m_axi_bvalid = 0;
    dut.m_axi_bresp = 0;
    tick(dut);
    tick(dut);
    dut.rst = 0;

    run_batch(dut, make_segments(256), false, 24);
#ifdef BUFFERED_WRITE_ENGINE
    run_batch(dut, make_segments(1024), false, 2000, false);
    // Cross two 4-KiB boundaries and leave multiple sequential bursts waiting
    // for deliberately delayed B responses.
    run_batch(dut, make_sequential_segments(130), false, 2000, false);
#else
    run_batch(dut, make_segments(1024), false, 2000, true);
#endif

    const Segment error_segment = make_segments(2).front();
    run_batch(dut, {error_segment}, true, 24);
    clear_error(dut);

    // Validation errors are consumed locally and never reach AXI.
    Segment invalid = error_segment;
    invalid.address = 1;
    dut.output_base = 0x100000;
    dut.seg_valid = 1;
    drive_data(dut, invalid);
    dut.eval();
    if (!dut.seg_ready) throw std::runtime_error("invalid input not accepted");
    tick(dut);
    dut.seg_valid = 0;
    tick(dut);
    if (!dut.write_error || !dut.drained || dut.m_axi_awvalid ||
        dut.m_axi_wvalid)
      throw std::runtime_error("invalid segment reached AXI or failed to drain");
    clear_error(dut);

    std::cout << "PASS validation_error\n";
    return 0;
  } catch (const std::exception &e) {
    std::cerr << "FAIL " << e.what() << '\n';
    return 1;
  }
}
