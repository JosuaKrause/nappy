#!/usr/bin/env bash
# Makes every run of fire_truck.py that compose.py reads, one after the other, each into a folder of its own.
#   render.sh DIR     from anywhere; DIR is a folder outside the repository
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,3s/^# //p' "$0"; exit 0 ;; esac
model="$(cd "$(dirname "$0")" && pwd)/fire_truck.py"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
run() {
    local name="$1"; shift
    echo "$name"
    blender --background --factory-startup --python-exit-code 1 --python "$model" -- --out "$runs/$name" "$@" >"$runs/$name.log" 2>&1
}
run now --blend "$runs/fire_truck.blend"
run approved --just nothing
run wheels --just axles --just hubs --just stripes
for count in 8 10; do run "bars-$count" --bars "$count" --only east --only west; done
for name in axles stripes basket nested white roof gear hubs; do run "without-$name" --without "$name" --only east; done
run without-tail --without tail --only north-west
for name in lamps fenders; do run "also-$name" --also "$name" --only east; done
run also-shutters --also shutters --only west
run slid --slide 20 --only east --only north-west
