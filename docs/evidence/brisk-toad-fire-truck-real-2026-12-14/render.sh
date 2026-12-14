#!/usr/bin/env bash
# Makes every run of fire_truck.py that compose.py reads, one after the other, each into a folder of its own.
#   render.sh DIR     from anywhere; DIR is a folder outside the repository
#
# Two runs are of earlier scripts, taken from the repository's history: `approved`, the truck with its railings, and
# `flat`, this truck with its panels, lockers and gear laid on as plain boxes. That one's basket is taken off and its ladder
# made as long as this one's, with the same ends. `modelled` is this truck without the parts that one lacks.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
model="$here/fire_truck.py"
run() {
    local name="$1"; shift
    echo "$name"
    blender --background --factory-startup --python-exit-code 1 --python "$model" -- --out "$runs/$name" "$@" >"$runs/$name.log" 2>&1
}
# An earlier script runs among links to the evidence folders, since it reads the other models' scripts beside its own.
earlier() {
    local name="$1" commit="$2" folder="$3" change="${4:-}"
    mkdir -p "$runs/then/$name-script"
    ln -sfn "$(dirname "$here")"/*/ "$runs/then/"
    git -C "$here" show "$commit:docs/evidence/$folder/fire_truck.py" | sed "$change" >"$runs/then/$name-script/fire_truck.py"
    model="$runs/then/$name-script/fire_truck.py"
    run "$name"
    model="$here/fire_truck.py"
}
earlier approved 49e27ad76215aef1fb032a8ac79eca763b081c7f brisk-toad-fire-truck-ladder-2026-12-14
earlier flat dd65cbe2a352452f5b0d93fde4bf37b32b950f61 brisk-toad-fire-truck-real-2026-12-14 \
    's/^BACKWARD = .*/BACKWARD = Lies(8.5, -27.8, (8.0, 0.6), 5.0)/; s/up=0.6, out=1.0/up=0.6, out=0.0/; s/^        basket(root, .*/        pass/'
parts=()
for name in mirrors windows doors jacks masts bumpers hoses; do parts+=(--without "$name"); done
run modelled "${parts[@]}"
run now --blend "$runs/fire_truck.blend"
run previous --without turned --without nested --without white
# The truck with nothing new but its wheels and what stands before them, which compose.py holds the wheels' picture against.
others=()
for name in turned nested white roof gear tail masts bumpers hoses; do
    others+=(--without "$name")
done
run wheels "${others[@]}"
run also-ten --bars 10 --only east
for name in axles stripes turned nested white roof gear hubs windows doors jacks; do
    run "without-$name" --without "$name" --only east
done
for name in tail masts; do run "without-$name" --without "$name" --only north-west; done
for name in mirrors bumpers; do run "without-$name" --without "$name" --only south-west; done
run without-hoses --without hoses --only west
for name in closed basket lamps fenders bars open; do run "also-$name" --also "$name" --only east; done
run also-shutters --also shutters --only west
run slid --slide 20 --only east --only north-west
