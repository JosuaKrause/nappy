#!/usr/bin/env bash
# Renders the larger fire truck with its lamps dark and shining, and cuts the shining lamps out.
#   render.sh DIR [WAY...]     from the repository, its docs/evidence whole; DIR is a folder outside it
#
# Writes DIR/renders and DIR/cuts, a folder `4` and a folder `2` in each for so many lamps on a corner of the cab, for each
# WAY it heads (all eight); CORNERS=4 in the environment makes those of the one alone. Two renders have every lamp shine
# once, `odd` and `even`, with no two neighbors in one. A render whose log ends well is not made again.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
shift
[ $# -gt 0 ] || set -- east south-east south south-west west north-west north north-east
truck="$here/../brisk-toad-a-larger-fire-truck-2026-12-21/fire_truck.py"
cut="$here/../lilac-lemur-flashing-lights-2026-12-22/cut_lamps.py"
declare -A shining=(
    [dark]=""
    [odd]="1 3 5 7 m_right front_left rear_red"
    [even]="2 4 6 8 m_left front_right rear_blue"
)
for corner in ${CORNERS:-4 2}; do
    for state in dark odd even; do
        out="$runs/renders/$corner/$state"
        [ -e "$out.done" ] && continue
        mkdir -p "$out"
        echo "$corner $state"
        SIDE_LAMPS=$corner SHINING="${shining[$state]}" blender -t 4 --background --factory-startup --python-exit-code 1 \
            --python "$truck" -- --out "$out" "${@/#/--view=}" >"$out.log" 2>&1
        touch "$out.done"
    done
    uv run --with numpy --with pillow python "$cut" --renders "$runs/renders/$corner" --vehicle fire_truck \
        --out "$runs/cuts/$corner"
done
