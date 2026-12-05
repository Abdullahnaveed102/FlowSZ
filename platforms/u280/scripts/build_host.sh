#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
xrt=${XRT_ROOT:-${XILINX_XRT:-/opt/xilinx/xrt}}
[[ -f "$xrt/include/xrt/xrt_device.h" ]] || { echo "Set XRT_ROOT to an XRT installation" >&2; exit 2; }
mkdir -p "$root/platforms/u280/build"
for name in flowsz_host flowsz_benchmark; do
  "${CXX:-g++}" -std=c++17 -O2 -Wall -Wextra -pthread \
    -I"$xrt/include" -I"$root/software/decoder" \
    "$root/platforms/u280/host/$name.cpp" "$root/software/decoder/flowsz_decoder.cpp" \
    -L"$xrt/lib" -Wl,-rpath,"$xrt/lib" -lxrt_coreutil \
    -o "$root/platforms/u280/build/$name"
done
