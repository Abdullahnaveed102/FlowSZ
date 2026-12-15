#!/usr/bin/env bash
# Build one or more complete FlowSZ compute units for the U280.
set -euo pipefail
if [[ $# -lt 1 || $# -gt 3 ]]; then
  echo "usage: $0 CORES [FREQUENCY_MHZ] [OUTPUT_DIRECTORY]" >&2; exit 2
fi
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
root=$(cd -- "$here/../.." && pwd)
cores=$1
case "$cores" in
  1) default_mhz=350 ;;
  2) default_mhz=325 ;;
  4) default_mhz=300 ;;
  8) default_mhz=275 ;;
  *) echo "CORES must be 1, 2, 4, or 8" >&2; exit 2 ;;
esac
mhz=${2:-$default_mhz}
[[ "$mhz" =~ ^[1-9][0-9]*$ ]] || { echo "invalid frequency" >&2; exit 2; }
: "${PLATFORM:?Set PLATFORM to the U280 .xpfm file}"
[[ -f "$PLATFORM" ]] || { echo "platform file not found: $PLATFORM" >&2; exit 2; }
for tool in vivado v++; do
  if ! command -v "$tool" >/dev/null; then
    echo "$tool is required to build the U280 image" >&2
    exit 2
  fi
done
out=${3:-$root/u280/build/${cores}core_${mhz}mhz}
[[ ! -e "$out" ]] || { echo "choose a new output directory: $out" >&2; exit 2; }
mkdir -p "$out"
out=$(cd -- "$out" && pwd)
platform=$(realpath -- "$PLATFORM")
if [[ -n ${FLOWSZ_RTL:-} ]]; then
  FLOWSZ_RTL=$(realpath -e -- "$FLOWSZ_RTL")
  export FLOWSZ_RTL
fi
config="$root/u280/config/${cores}core.cfg"
xo="$out/FlowSZKernel.xo"
cd "$out"
vivado -mode batch -source "$here/package_kernel.tcl" \
  -tclargs "$root" "$out/package" "$xo" 2>&1 | tee package.log
cu_list="FlowSZKernel_1"
for ((i=2; i<=cores; ++i)); do cu_list+=",FlowSZKernel_$i"; done
v++ --link --target hw --platform "$platform" --config "$config" \
  --freqhz "$((mhz*1000000)):$cu_list" \
  --temp_dir "$out/work" --report_dir "$out/reports" --log_dir "$out/logs" \
  --output "$out/flowsz_${cores}core_${mhz}mhz.xclbin" "$xo" 2>&1 | tee link.log
sha256sum "flowsz_${cores}core_${mhz}mhz.xclbin" > SHA256SUMS
echo "$out/flowsz_${cores}core_${mhz}mhz.xclbin"
