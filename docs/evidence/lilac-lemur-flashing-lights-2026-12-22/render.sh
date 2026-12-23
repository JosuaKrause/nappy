#!/usr/bin/env bash
# Renders the police car and the fire truck with their lamps dark and with each lamp on, one after the other.
#   render.sh DIR     from the repository, its docs/evidence whole; DIR is a folder outside it
#
# A render whose log ends well is not made again, so a run that was stopped goes on where it stopped. The police car in the
# game is `tools/render-models.sh police-car`; this renders what `cut_lamps.py` cuts the shining lamps out of, the larger
# truck with two and with four lamps on each corner, and the police car at the size to come.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
truck="$here/../brisk-toad-a-larger-fire-truck-2026-12-21/fire_truck.py"
run() {
    local name="$1" script="$2"
    shift 2
    [ -e "$runs/$name.done" ] && return
    echo "$name"
    blender -t 4 --background --factory-startup --python-exit-code 1 --python "$script" -- --out "$runs/$name" "$@" \
        >"$runs/$name.log" 2>&1
    touch "$runs/$name.done"
}
# lit ROW LAMP WAY...: the truck with ROW lamps on each corner and LAMP on (`dark` for none), heading each WAY.
lit() {
    local row="$1" lamp="$2"
    shift 2
    mkdir -p "$runs/truck-$row"
    SIDE_LAMPS=$row SHINING=${lamp/dark/} run "truck-$row/$lamp" "$truck" "${@/#/--view=}"
}
all=(east south-east south south-west west north-west north north-east)
ahead=(east south-east south south-west west)
run police-1.00 "$here/police_lamps.py"
lit 2 dark "${all[@]}"
for lamp in 1 2 3 4 m_left m_right; do lit 2 "$lamp" "${all[@]}"; done
for lamp in front_left front_right; do lit 2 "$lamp" "${ahead[@]}"; done
for lamp in dark 1 2 3 4 5 6 7 8; do lit 4 "$lamp" "${all[@]}"; done
run truck-driven "$truck" --crew
run police-1.90 "$here/police_lamps.py" --size 1.9
run police-1.90-car "$here/../art-real-size-moving-vehicles-2026-12-15/render.py" --vehicle police_car --size 1.9
