#!/usr/bin/env bash
# Renders the van and the one from before, and copies their pictures into this folder, in the form the other modelled
# vehicles have.
#   render.sh DIR FILE     from anywhere; DIR is a folder outside the repository, for what Blender writes on the way, and
#                          FILE the script of the van before, as the README lays it
#
# `models/1.00/` is the van, `models/1.90/` the one from before.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
run() {
    local name="$1" script="$2"; shift 2
    echo "$name"
    blender --background --factory-startup --python-exit-code 1 --python "$here/$script.py" -- \
        --out "$runs/$name" "$@" >"$runs/$name.log" 2>&1
}
now="$here/models/1.00/moving_van" before="$here/models/1.90/moving_van"
mkdir -p "$now/shadow" "$before/shadow"
run before before --model "$2"
cp "$runs/before"/moving_van_{east,north}.png "$runs/before/report.json" "$before/"
cp "$runs/before"/shadow/moving_van_*.png "$before/shadow/"
run now moving_van --blend "$runs/moving_van.blend"
cp "$runs/now"/moving_van_{north,south}{,-east,-west}.png "$runs/now"/moving_van_{east,west}.png \
    "$runs/now/report.json" "$now/"
cp "$runs/now"/shadow/moving_van_*.png "$now/shadow/"
cp "$runs/now/measures.json" "$runs/moving_van.blend" "$here/"
