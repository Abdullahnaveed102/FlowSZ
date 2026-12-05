#include "VFlowSZWriteAligner.h"
#include "verilated.h"

#include <array>
#include <cstdint>
#include <iostream>
#include <random>
#include <stdexcept>
#include <vector>

struct Write {
  uint64_t address;
  unsigned bytes;
  std::array<uint8_t, 128> data;
};

static void tick(VFlowSZWriteAligner &dut) {
  dut.clk = 0;
  dut.eval();
  dut.clk = 1;
  dut.eval();
  dut.clk = 0;
  dut.eval();
}

int main() {
  try {
    std::mt19937 rng(0x2802023);
    std::vector<Write> writes;
    for (unsigned offset : {0u, 1u, 3u, 4u, 31u, 32u, 60u, 63u}) {
      for (unsigned bytes : {1u, 4u, 24u, 64u, 65u, 128u}) {
        Write w{512 + offset, bytes, {}};
        for (auto &b : w.data) b = uint8_t(rng());
        writes.push_back(w);
      }
    }
    // Addressed backpatch, including overlap with the first global header.
    for (uint64_t address : {0ull, 24ull, 0ull, 4092ull}) {
      Write w{address, 24, {}};
      for (auto &b : w.data) b = uint8_t(rng());
      writes.push_back(w);
    }
    for (unsigned test = 0; test < 200; ++test) {
      Write w{uint64_t(rng() % 4096), unsigned(1 + rng() % 128), {}};
      for (auto &b : w.data) b = uint8_t(rng());
      writes.push_back(w);
    }

    VFlowSZWriteAligner dut;
    dut.clk = 0;
    dut.rst = 1;
    dut.i_valid = 0;
    dut.o_ready = 0;
    tick(dut);
    tick(dut);
    dut.rst = 0;
    std::vector<uint8_t> expected(8192, 0), actual(8192, 0);
    uint64_t cycles = 0, segments = 0;
    for (const auto &w : writes) {
      bool injected = false, complete = false;
      unsigned observed = 0;
      const unsigned required = unsigned((w.address + w.bytes - 1) / 64 -
                                         w.address / 64 + 1);
      while (!complete && cycles < 100000) {
        dut.i_valid = !injected;
        dut.i_address = w.address;
        for (unsigned word = 0; word < 32; ++word) {
          dut.i_data[word] = uint32_t(w.data[word * 4]) |
                             (uint32_t(w.data[word * 4 + 1]) << 8) |
                             (uint32_t(w.data[word * 4 + 2]) << 16) |
                             (uint32_t(w.data[word * 4 + 3]) << 24);
        }
        for (unsigned word = 0; word < 4; ++word) {
          const unsigned remain = w.bytes > word * 32 ? w.bytes - word * 32 : 0;
          dut.i_keep[word] = remain >= 32 ? 0xffffffffu :
                             remain == 0 ? 0u : ((1u << remain) - 1u);
        }
        dut.o_ready = (rng() % 4) != 0;
        dut.eval();
        const bool input_fire = dut.i_valid && dut.i_ready;
        const bool output_fire = dut.o_valid && dut.o_ready;
        if (input_fire) {
          injected = true;
          for (unsigned b = 0; b < w.bytes; ++b)
            expected.at(w.address + b) = w.data[b];
        }
        if (output_fire) {
          if ((dut.o_address & 63) || dut.o_strb == 0)
            throw std::runtime_error("invalid aligned segment");
          if (dut.o_address != (w.address & ~63ull) + uint64_t(observed) * 64)
            throw std::runtime_error("segment address/order mismatch");
          if (bool(dut.o_last) != (observed + 1 == required))
            throw std::runtime_error("segment last mismatch");
          for (unsigned b = 0; b < 64; ++b) {
            if ((dut.o_strb >> b) & 1ull)
              actual.at(dut.o_address + b) =
                  uint8_t(dut.o_data[b / 4] >> (8 * (b % 4)));
          }
          ++observed;
          ++segments;
          complete = dut.o_last;
        }
        tick(dut);
        ++cycles;
      }
      if (!injected || !complete || observed != required || actual != expected)
        throw std::runtime_error("byte-exact aligned output mismatch");
    }
    std::cout << "PASS writes=" << writes.size() << " segments=" << segments
              << " cycles=" << cycles << '\n';
    return 0;
  } catch (const std::exception &e) {
    std::cerr << "FAIL " << e.what() << '\n';
    return 1;
  }
}
