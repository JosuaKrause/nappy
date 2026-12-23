#!/usr/bin/env bash
# Renders the police car and the fire truck with their lights for the sheets and the clip, one after the other.
#   render.sh DIR     from the repository, its docs/evidence whole; DIR is a folder outside it
#
# It takes about an hour with 4 threads. The police car in the game is `tools/render-models.sh police-car`, and the fire
# truck's own pictures are its folder's `render.sh`; this one renders what `compose.py` puts beside them: the police car
# at the size to come (before and now), and both vehicles with one side of their lights on.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
evidence="$(cd "$(dirname "$0")/.." && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
before=30afb539f22b93fb1606b2e1c460d07ba10e47b8
wheels=busy-koala-wheels-with-spokes-2026-12-14/wheels.py
sized=art-real-size-moving-vehicles-2026-12-15/render.py
truck=brisk-toad-a-larger-fire-truck-2026-12-21/fire_truck.py
run() {
    local name="$1" script="$2"
    shift 2
    echo "$name"
    blender -t 4 --background --factory-startup --python-exit-code 1 --python "$script" -- --out "$runs/$name" "$@" \
        >"$runs/$name.log" 2>&1
}
mkdir -p "$runs/old"
git -C "$evidence" archive "$before" art-real-size-moving-vehicles-2026-12-15 brisk-toad-blender-police-car-2026-12-14 \
    busy-koala-wheels-with-spokes-2026-12-14 coral-hedgehog-long-shadows-2026-12-14 rosy-dolphin-blender-car-2026-12-13 \
    speckled-magpie-blender-walker-2026-12-13 tiny-badger-blender-car-parts-2026-12-13 | tar -x -C "$runs/old"
run before-1.90 "$runs/old/$sized" --vehicle police_car --size 1.9
run police-1.90 "$evidence/$sized" --vehicle police_car --size 1.9
run game "$evidence/$wheels" --car police_car
for lamp in blue red; do
    SHINING=$lamp run "police-1.90-$lamp" "$evidence/$sized" --vehicle police_car --size 1.9
    SHINING=$lamp run "game-$lamp" "$evidence/$wheels" --car police_car
done
for lamp in left right; do
    SHINING=$lamp run "truck-$lamp" "$evidence/$truck" --view east --view south-east
done
