#!/usr/bin/env bash
# Renders the truck and the one from before, and copies their pictures into this folder, in the form the other modelled
# vehicles have.
#   render.sh DIR     from anywhere; DIR is a folder outside the repository, for what Blender writes on the way
#
# `models/1.00/` is the truck, its wheels in three steps where they are seen turning; `models/1.90/` is the one from before.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
run() {
    local name="$1" script="$2"; shift 2
    echo "$name"
    blender --background --factory-startup --python-exit-code 1 --python "$here/$script.py" -- \
        --out "$runs/$name" "$@" >"$runs/$name.log" 2>&1
}
now="$here/models/1.00/army_truck" before="$here/models/1.90/army_truck"
turning=(east south-east south-west west north-west north-east)
mkdir -p "$now/shadow" "$before/shadow"
run still army_truck --blend "$runs/army_truck.blend"
cp "$runs/still"/army_truck_*.png "$runs/still/report.json" "$now/"
cp "$runs/still"/shadow/army_truck_*.png "$now/shadow/"
cp "$runs/still/measures.json" "$runs/army_truck.blend" "$here/"
for step in 1 2; do
    run "step-$step" army_truck --step "$step" "${turning[@]/#/--view=}"
    for way in "${turning[@]}"; do
        cp "$runs/step-$step/army_truck_${way}_wheels.png" "$now/army_truck_${way}_wheels_$step.png"
    done
done
run before before
cp "$runs/before"/army_truck_{east,north}.png "$runs/before/report.json" "$before/"
cp "$runs/before"/shadow/army_truck_*.png "$before/shadow/"
