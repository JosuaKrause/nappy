#!/usr/bin/env bash
# Renders the truck and copies its pictures into this folder, in the form the other modelled vehicles have.
#   render.sh DIR     from anywhere; DIR is a folder outside the repository, for what Blender writes on the way
#
# `models/` is the truck with nobody in it, its wheels in three steps where they are seen turning; `models-driven/` is
# it with two firefighters in front.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
run() {
    local name="$1"; shift
    echo "$name"
    blender -t 4 --background --factory-startup --python-exit-code 1 --python "$here/fire_truck.py" -- \
        --out "$runs/$name" "$@" >"$runs/$name.log" 2>&1
}
keep() {
    local to="$here/$2/1.00/fire_truck"
    mkdir -p "$to/shadow"
    cp "$runs/$1"/fire_truck_*.png "$runs/$1/report.json" "$to/"
    cp "$runs/$1"/shadow/fire_truck_*.png "$to/shadow/"
}
turning=(east south-east south-west west north-west north-east)
run still --blend "$runs/fire_truck.blend"
keep still models
cp "$runs/still/measures.json" "$here/"
cp "$runs/fire_truck.blend" "$here/"
for step in 1 2; do
    run "step-$step" --step "$step" "${turning[@]/#/--view=}"
    for way in "${turning[@]}"; do
        cp "$runs/step-$step/fire_truck_${way}_wheels.png" "$here/models/1.00/fire_truck/fire_truck_${way}_wheels_$step.png"
    done
done
run driven --crew
keep driven models-driven
