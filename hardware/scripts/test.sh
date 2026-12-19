#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$here/.."
# Disable Verilator's precompiled headers to avoid a conflict with the
# header that chiseltest includes in each compilation unit.
export MAKEFLAGS="${MAKEFLAGS:-} VK_PCH_I_FAST= VK_PCH_I_SLOW="
if [[ $# -eq 0 ]]; then
  set -- test
fi
exec sbt "$@"
