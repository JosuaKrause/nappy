#!/usr/bin/env bash
# Makes the clips again, everything they are made from first: one command for any of them.
#   make.sh DIR [clip...]     from the repository root; DIR is a folder outside the repository, which keeps what is
#                             made on the way, so that a second run makes only what is not there yet; without a clip,
#                             all of them. The clips are written to DIR/clips.
#   clips: car taxi police-car unmarked-van riot-van army-truck fire-truck, and sheet for the still of all of them
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="docs/evidence/art-real-size-moving-vehicles-2026-12-15"
[ -f "$here/make.sh" ] || { echo "make.sh: run it from the repository root" >&2; exit 2; }
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
shift
clips=("$@")
[ ${#clips[@]} -gt 0 ] || clips=(car taxi police-car unmarked-van riot-van army-truck fire-truck sheet)
declare -A needs=(
    [car]="car" [taxi]="taxi car" [police-car]="police_car" [unmarked-van]="unmarked_van"
    [riot-van]="riot_van" [army-truck]="army_truck" [fire-truck]="fire_truck"
    [sheet]="car taxi police_car unmarked_van riot_van army_truck fire_truck"
)
for clip in "${clips[@]}"; do
    [ -n "${needs[$clip]:-}" ] || { echo "make.sh: no clip called $clip" >&2; exit 2; }
done

# The houses' tiles, and today's drawings of the vehicles and of the people round them, at the game's size.
if [ ! -d "$runs/houses" ]; then
    tools/svg-preview.sh --scale 1 --out "$runs/houses" \
        art/buildings/{wall,wall_base,roof,roof_edge_n,roof_edge_s,roof_edge_e,roof_edge_w,entrance_door,window_dark,window_lit}.svg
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
for clip in "${clips[@]}"; do
    [ "$clip" = fire-truck ] || only+=(--only "$clip")
done
if [ ${#only[@]} -gt 0 ]; then
    uv run python "$here/clips.py" --renders "$runs/renders" --today "$runs/today" --houses "$runs/houses" \
        --parent "$runs/parent" --out "$runs/clips" "${only[@]}"
fi
# The fire truck's firefighters, their hose laid round the truck at real size and their water, by their own scripts.
if [[ " ${clips[*]} " == *" fire-truck "* ]]; then
    if [ ! -f "$runs/firefighters/water.json" ]; then
        timeout 5400 blender --background --factory-startup --python-exit-code 1 --python "$here/here.py" -- \
            firefighter.py --out "$runs/firefighters" >"$runs/firefighters.log" 2>&1
        uv run python "$here/here.py" water.py --renders "$runs/firefighters"
    fi
    uv run python "$here/firetruck.py" --renders "$runs/renders" --firefighters "$runs/firefighters" \
        --today "$runs/today" --houses "$runs/houses" --parent "$runs/parent" --out "$runs/clips"
fi
