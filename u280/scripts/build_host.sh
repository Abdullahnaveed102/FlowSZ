#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
root=$(cd -- "$here/../.." && pwd)
xrt=${XRT_ROOT:-${XILINX_XRT:-/opt/xilinx/xrt}}
if [[ ! -f "$xrt/include/xrt/xrt_device.h" ]]; then
  echo "Set XRT_ROOT to the XRT installation directory" >&2
  exit 2
fi
mkdir -p "$root/u280/build"
for name in flowsz_host flowsz_benchmark; do
  sources=("$root/u280/host/$name.cpp")
  if [[ "$name" == flowsz_host ]]; then
    sources+=("$root/software/decoder/flowsz_decoder.cpp")
  fi
  "${CXX:-g++}" -std=c++17 -O2 -Wall -Wextra -pthread \
    -I"$xrt/include" -I"$root/software/decoder" \
    "${sources[@]}" \
    -L"$xrt/lib" -Wl,-rpath,"$xrt/lib" -lxrt_coreutil \
    -o "$root/u280/build/$name"
done
