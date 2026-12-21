#!/usr/bin/env bash
# Probe j4 (round 2, the joint plan): days walked by the real game, mark -> task -> calm -> home,
# the way tests/probes/m184_route_timing.gd walks them (the same flags), but one Godot at a time
# and on a user-data folder of its own. Prints the game's own `route` lines of each run's log.
#
#   j4_walked_days.sh <scratch export of main> <godot binary> <user-data folder> <days> <seeds>
#
# Run it once on the export as it is and once with Tuning.BLOCK_SIZE set to 12 in the export.
set -euo pipefail
if [[ $# -ne 5 || "$1" == "-h" || "$1" == "--help" ]]; then
    sed -n '2,9p' "$0"; exit 2
fi
tree="$1"; godot="$2"; data="$3"; days="$4"; seeds="$5"
export XDG_DATA_HOME="$data/data" XDG_CONFIG_HOME="$data/config" XDG_CACHE_HOME="$data/cache"
grep -n "^const BLOCK_SIZE" "$tree/src/autoload/tuning.gd"
for day in $days; do
    for seed in $seeds; do
        rm -rf "$XDG_DATA_HOME"/godot/app_userdata/*/telemetry
        start=$(date +%s)
        timeout 240 "$godot" --headless --path "$tree" -- --day "$day" --seed "$seed" \
            --route mark,task,calm,home --no-save --no-title --invincible >/dev/null 2>&1 || true
        echo "== day $day seed $seed ($(( $(date +%s) - start )) s of wall clock)"
        find "$XDG_DATA_HOME/godot/app_userdata" -name run.log -newermt "@$start" -print0 \
            | xargs -0 -r grep -h " route " | sed -E 's/^ *//' | cut -c1-200 || echo "   no route lines"
    done
done
