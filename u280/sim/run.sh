#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
root=$(cd -- "$here/../.." && pwd)
rtl="$root/u280/rtl"
selected=${1:-all}
case "$selected" in
  all|kernel|aligner|reader|writer) ;;
  *) echo "usage: $0 [all|kernel|aligner|reader|writer]" >&2; exit 2 ;;
esac

for target in aligner reader writer kernel; do
  [[ "$selected" == all || "$selected" == "$target" ]] || continue
  build="$root/u280/build/sim_$target"
  mkdir -p "$build"
  case "$target" in
    aligner) top=FlowSZWriteAligner; bench=write_aligner_tb.cpp ;;
    reader)  top=FlowSZAxiReadEngine; bench=axi_read_engine_tb.cpp ;;
    writer)  top=FlowSZBufferedWriteEngine; bench=axi_write_engine_tb.cpp ;;
    kernel)  top=FlowSZKernel; bench=kernel_tb.cpp ;;
  esac

  sources=("$rtl/$top.sv")
  if [[ "$target" == kernel ]]; then
    sources=("${FLOWSZ_RTL:-$root/hardware/rtl/FlowSZCore.v}" "$rtl"/*.sv)
  fi
  if ! verilator --cc --exe --build -j "${JOBS:-4}" -Wno-fatal \
    --top-module "$top" --Mdir "$build" "${sources[@]}" "$here/$bench" \
    -o testbench > "$build/build.log" 2>&1; then
    tail -n 60 "$build/build.log" >&2
    exit 1
  fi

  if [[ "$target" == kernel ]]; then
    python3 -B "$here/generate_fixtures.py" "$build/fixtures" --testbench "$build/testbench"
  else
    "$build/testbench"
  fi
done
