#!/usr/bin/env bash
# Renders the police car with its lamps dark and with each of them on, in the game today and at the size to come.
#   render.sh DIR     from the repository, its docs/evidence whole; DIR is a folder outside it
#
# A render whose log ends well is not made again, so a run that was stopped goes on where it stopped. The police car in the
# game is `tools/render-models.sh police-car`; this renders what `cut_lamps.py` cuts the shining lamps out of.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
run() {
    local name="$1" script="$2"
    shift 2
    [ -e "$runs/$name.done" ] && return
    echo "$name"
    blender -t 4 --background --factory-startup --python-exit-code 1 --python "$script" -- --out "$runs/$name" "$@" \
        >"$runs/$name.log" 2>&1
    touch "$runs/$name.done"
}
run police-1.00 "$here/police_lamps.py"
run police-1.90 "$here/police_lamps.py" --size 1.9
run police-1.90-car "$here/../art-real-size-moving-vehicles-2026-12-15/render.py" --vehicle police_car --size 1.9
