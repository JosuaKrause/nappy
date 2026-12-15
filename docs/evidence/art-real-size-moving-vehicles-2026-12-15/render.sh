#!/usr/bin/env bash
# Renders every vehicle of the clips at real size, one after the other, each into DIR/<vehicle>/.
#   render.sh DIR [vehicle...]     from anywhere; DIR is a folder outside the repository; without a vehicle, all of them
#   SIZE=1.90 render.sh ...        another size than 1.9 times today's
#
# The firefighters, who stay the size of people, are rendered by their own script (README, "Make them again").
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
shift
vehicles=("$@")
[ ${#vehicles[@]} -gt 0 ] || vehicles=(car taxi police_car unmarked_van riot_van army_truck fire_truck)
for vehicle in "${vehicles[@]}"; do
    echo "$vehicle"
    timeout 3600 blender --background --factory-startup --python-exit-code 1 --python "$here/render.py" -- \
        --vehicle "$vehicle" --size "${SIZE:-1.9}" --out "$runs/$vehicle" >"$runs/$vehicle.log" 2>&1
done
