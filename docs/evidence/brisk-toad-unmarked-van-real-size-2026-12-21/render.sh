#!/usr/bin/env bash
# Renders the van and copies its pictures into this folder, in the form the other modelled vehicles have.
#   render.sh DIR     from anywhere; DIR is a folder outside the repository, for what Blender writes on the way
#
# `models/1.00/` is the van with its doors shut, its wheels in three steps where they are seen turning, `models/1.90/` the
# van before, and `models-open/` the van with its right or its left door open, in the headings that show it.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
name=unmarked_van
run() {
    local script="$1" to="$2"; shift 2
    echo "$to"
    blender --background --factory-startup --python-exit-code 1 --python "$here/$script.py" -- \
        --out "$runs/$to" "$@" >"$runs/$to.log" 2>&1
}
keep() { # what a run wrote, and where to; without the parts when "whole" is asked for
    local to="$here/$2/$name" path
    mkdir -p "$to/shadow"
    for path in "$runs/$1/${name}"_*.png; do
        case "$path" in *_body.png | *_wheels.png) [ "${3:-}" = whole ] || cp "$path" "$to/" ;; *) cp "$path" "$to/" ;; esac
    done
    cp "$runs/$1/report.json" "$to/"
    cp "$runs/$1/shadow/${name}"_*.png "$to/shadow/"
}
turning=(east south-east south-west west north-west north-east)
run $name shut --blend "$runs/$name.blend"
keep shut models/1.00
cp "$runs/shut/measures.json" "$runs/$name.blend" "$here/"
for step in 1 2; do
    run $name "step-$step" --step "$step" "${turning[@]/#/--view=}"
    for way in "${turning[@]}"; do
        cp "$runs/step-$step/${name}_${way}_wheels.png" "$here/models/1.00/$name/${name}_${way}_wheels_$step.png"
    done
done
for side in right left; do
    run $name "open-$side" --open "$side"
    keep "open-$side" "models-open/$side/1.00" whole
done
run before before
keep before models/1.90 whole
