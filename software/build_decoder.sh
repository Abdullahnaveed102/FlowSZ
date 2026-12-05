#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
mkdir -p "$here/build"
"${CXX:-g++}" -std=c++17 -O2 -Wall -Wextra -Wpedantic \
  "$here/decoder/flowsz_decoder.cpp" "$here/decoder/verify_frame.cpp" \
  -o "$here/build/verify_frame"
echo "$here/build/verify_frame"
