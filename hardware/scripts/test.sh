#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$here/.."
# chiseltest supplies its own forced include. Disable the conflicting
# Verilator precompiled header.
export MAKEFLAGS="${MAKEFLAGS:-} VK_PCH_I_FAST= VK_PCH_I_SLOW="
if [[ $# -eq 0 ]]; then
  set -- test
fi
exec sbt "$@"
