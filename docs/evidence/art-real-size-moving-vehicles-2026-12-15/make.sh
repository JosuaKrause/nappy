#!/usr/bin/env bash
# Makes the clips again, everything they are made from first: one command for any of them.
#   make.sh DIR [clip...]     from the repository root; DIR is a folder outside the repository, which keeps what is
#                             made on the way, so that a second run makes only what is not there yet; without a clip,
#                             all of them. The clips are written to DIR/clips.
#   clips: car taxi police-car unmarked-van riot-van army-truck
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="docs/evidence/art-real-size-moving-vehicles-2026-12-15"
[ -f "$here/make.sh" ] || { echo "make.sh: run it from the repository root" >&2; exit 2; }
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
shift
clips=("$@")
[ ${#clips[@]} -gt 0 ] || clips=(car taxi police-car unmarked-van riot-van army-truck)
declare -A needs=(
    [car]="car" [taxi]="taxi car" [police-car]="police_car" [unmarked-van]="unmarked_van"
    [riot-van]="riot_van" [army-truck]="army_truck"
)
for clip in "${clips[@]}"; do
    [ -n "${needs[$clip]:-}" ] || { echo "make.sh: no clip called $clip" >&2; exit 2; }
done

# The houses' tiles, and today's drawings of the vehicles and of the people round them, at the game's size.
if [ ! -d "$runs/houses" ]; then
    tools/svg-preview.sh --scale 1 --out "$runs/houses" \
        art/buildings/{wall,wall_base,roof,roof_edge_n,roof_edge_s,roof_edge_e,roof_edge_w,entrance_door}.svg
fi
if [ ! -d "$runs/today" ]; then
    tools/svg-preview.sh --scale 1 --out "$runs/today" art/events/police_car*.svg art/events/unmarked_van*.svg \
        art/events/riot_van*.svg art/events/army_truck*.svg art/events/fire_engine*.svg \
        art/checkpoints/guard_standing*.svg art/checkpoints/guard_alert*.svg art/checkpoints/guard_lunging*.svg \
        art/events/held_passer_by_*.svg
fi
# The modelled parent and stroller, as pull request #2311 puts them in the game.
if [ ! -d "$runs/parent" ]; then
    mkdir -p "$runs/parent"
    git archive 2e7ec12adc1c9bb1a60d3a363003bbcb598a1c7a art/illustrated/mother art/illustrated/stroller |
        tar -x -C "$runs/parent"
fi
# The vehicles at real size, each rendered once.
for clip in "${clips[@]}"; do
    for vehicle in ${needs[$clip]}; do
        [ -f "$runs/renders/$vehicle/report.json" ] || "$here/render.sh" "$runs/renders" "$vehicle"
    done
done
only=()
for clip in "${clips[@]}"; do only+=(--only "$clip"); done
uv run python "$here/clips.py" --renders "$runs/renders" --today "$runs/today" --houses "$runs/houses" \
    --parent "$runs/parent" --out "$runs/clips" "${only[@]}"
