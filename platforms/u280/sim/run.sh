#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
rtl="$root/platforms/u280/rtl"
selected=${1:-all}
case "$selected" in all|kernel|aligner|reader|writer) ;; *) echo "usage: $0 [all|kernel|aligner|reader|writer]" >&2; exit 2 ;; esac
for target in aligner reader writer kernel; do
  [[ "$selected" == all || "$selected" == "$target" ]] || continue
  build="$root/platforms/u280/build/sim_$target"
  mkdir -p "$build"
  flags=()
  case "$target" in
    aligner) top=FlowSZWriteAligner; bench=write_aligner_tb.cpp; sources=("$rtl/$top.sv") ;;
    reader) top=FlowSZAxiReadEngine; bench=axi_read_engine_tb.cpp; sources=("$rtl/$top.sv") ;;
    writer) top=FlowSZBufferedWriteEngine; bench=axi_write_engine_tb.cpp; flags=(-CFLAGS -DBUFFERED_WRITE_ENGINE); sources=("$rtl/$top.sv") ;;
    kernel) top=FlowSZKernel; bench=kernel_tb.cpp
      sources=("${FLOWSZ_RTL:-$root/hardware/rtl/FlowSZRegisteredCore.v}" "$rtl"/*.sv) ;;
  esac
  verilator --cc --exe --build -j "${JOBS:-4}" -Wno-fatal \
    --top-module "$top" --Mdir "$build" "${flags[@]}" "${sources[@]}" "$here/$bench" -o testbench \
    > "$build/build.log" 2>&1 || { tail -60 "$build/build.log"; exit 1; }
  if [[ "$target" != kernel ]]; then "$build/testbench"; continue; fi
  python3 "$root/software/examples/generate_fixtures.py" "$build/fixtures"
  python3 - "$build" <<'PYTEST'
import json, subprocess, sys
from pathlib import Path
build = Path(sys.argv[1]); fixtures = build / "fixtures"
for case in json.loads((fixtures / "manifest.json").read_text()):
    subprocess.run([str(build / "testbench"), str(fixtures / (case["name"]+".input.f32")),
                    str(fixtures / (case["name"]+".expected.fsz2")), case["bound_bits"], "4"], check=True)
PYTEST
done
