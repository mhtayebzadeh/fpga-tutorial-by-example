#!/bin/bash
# build.sh - turn a project's Verilog code into a file for the FPGA (Linux, ISE 14.7)
#
#   ./build.sh blink      ->  blink/build/blink.bin
#
# A project folder has one .ucf file. The main module has the same name as it.
# If ISE is not in /opt/Xilinx/14.7, set XILINX_SETTINGS to your settings64.sh.
set -e

CHIP=xc6slx9-2-tqg144
SETTINGS="${XILINX_SETTINGS:-/opt/Xilinx/14.7/ISE_DS/settings64.sh}"
ROOT="$(cd "$(dirname "$0")" && pwd)"
PROJECT="$ROOT/${1%/}"

UCF="$(ls "$PROJECT"/*.ucf 2>/dev/null | head -1)"
if [ -z "$1" ] || [ -z "$UCF" ]; then
    echo "usage: ./build.sh PROJECT     (example: ./build.sh blink)"
    exit 1
fi
TOP="$(basename "$UCF" .ucf)"

if [ ! -f "$SETTINGS" ]; then
    echo "ISE not found: $SETTINGS"
    exit 1
fi
source "$SETTINGS" "$(dirname "$SETTINGS")" > /dev/null

# start with an empty build folder, so old results are never used by mistake
rm -rf "$PROJECT/build"
mkdir -p "$PROJECT/build/tmp"
cd "$PROJECT/build"

# list of Verilog files: shared modules (if any) + this project
for f in "$ROOT"/common/*.v "$PROJECT"/*.v; do
    if [ -f "$f" ]; then echo "verilog work \"$f\""; fi
done > "$TOP.prj"

echo "set -tmpdir tmp
run -ifn $TOP.prj -ifmt mixed -top $TOP -ofn $TOP.ngc -p $CHIP -opt_mode Speed -opt_level 1" > "$TOP.xst"

# run one step; show its messages only if it fails
step() {
    echo "$1"
    local log="$2"
    shift 2
    "$@" > "$log" 2>&1 || { tail -40 "$log"; echo "FAILED"; exit 1; }
}

step "1/5 Verilog -> logic gates"        1-xst.log      xst -ifn "$TOP.xst" -ofn "$TOP.syr"
step "2/5 Add the pins from the .ucf"    2-ngdbuild.log ngdbuild -p $CHIP -uc "$UCF" "$TOP.ngc" "$TOP.ngd"
step "3/5 Fit the gates into this chip"  3-map.log      map -w -p $CHIP -o map.ncd "$TOP.ngd" "$TOP.pcf"
step "4/5 Place and connect everything"  4-par.log      par -w map.ncd "$TOP.ncd" "$TOP.pcf"
step "5/5 Make the file for the FPGA"    5-bitgen.log   bitgen -w -g Binary:yes "$TOP.ncd"

if ! grep -q "All constraints were met" "$TOP.par"; then
    echo "WARNING: the circuit may be too slow for the clock. See build/$TOP.par"
fi
echo "Done: ${1%/}/build/$TOP.bin"
