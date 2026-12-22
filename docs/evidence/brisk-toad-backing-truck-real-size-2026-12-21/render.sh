#!/usr/bin/env bash
# Renders the truck and the one from before, and copies their pictures into this folder, in the form the other modelled
# vehicles have.
#   render.sh DIR     from anywhere; DIR is a folder outside the repository, for what Blender writes on the way
#
# `models/1.00/` is the truck, which never drives, so its wheels have one step; `models/1.90/` is the one from before.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
run() {
    local name="$1" script="$2"; shift 2
    echo "$name"
    blender --background --factory-startup --python-exit-code 1 --python "$here/$script.py" -- \
        --out "$runs/$name" "$@" >"$runs/$name.log" 2>&1
}
now="$here/models/1.00/backing_truck" before="$here/models/1.90/backing_truck"
mkdir -p "$now/shadow" "$before/shadow"
run now backing_truck --blend "$runs/backing_truck.blend"
cp "$runs/now"/backing_truck_*.png "$runs/now/report.json" "$now/"
cp "$runs/now"/shadow/backing_truck_*.png "$now/shadow/"
cp "$runs/now/measures.json" "$runs/backing_truck.blend" "$here/"
run before before
cp "$runs/before"/backing_truck_{east,north}.png "$runs/before/report.json" "$before/"
cp "$runs/before"/shadow/backing_truck_*.png "$before/shadow/"
