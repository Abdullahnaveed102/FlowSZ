#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$here/.."
# chiseltest supplies its own forced include. Avoid a conflicting Verilator 5
# precompiled-header include; generated C++ remains unchanged.
export MAKEFLAGS="${MAKEFLAGS:-} VK_PCH_I_FAST= VK_PCH_I_SLOW="
if [[ $# -eq 0 ]]; then set -- test; fi
exec sbt "$@"
