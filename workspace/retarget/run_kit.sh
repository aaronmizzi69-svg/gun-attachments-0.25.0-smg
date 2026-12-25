#!/bin/sh
# run_kit.sh <frames folder> [guns]: checks and sheets for every gun, side by side
cd "$(dirname "$0")"; O=$1; shift
for g in ${@:-smg lmg sniper ar15 rifle}; do (godot --headless --path . -s kit.gd -- $g check 2>&1 | grep -E 'SCRIPT|Parse|kit.gd:|^lmg|^smg|^sni|^ar|^rif|^ [rd]|FAIL|contact|reach|bend|fit'
for v in "reload 20 side" "reload 20 fp" "draw 10 fp"; do set -- $v; xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy -s kit.gd -- $g sheet $1 $2 "$O/k_${g}_$1_$3.png" $3 >/dev/null 2>&1; done) & done; wait
