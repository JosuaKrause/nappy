#!/usr/bin/env bash
# Renders every vehicle at every size that compose.py reads, one after the other, and keeps the game's pictures in models/.
#   render.sh DIR [vehicle...]     from anywhere; DIR is a folder outside the repository; without a vehicle, all of them
#   SIZES="1.50 1.60" render.sh ...     other sizes than 1.00 1.25 1.90, each times the one of today, with two decimals
#
# The repair van comes twice a size: in repair_van/ with the worker as big as the people who walk by, and in
# repair_van_fits/ with the worker the van has room for, who is 1/1.9 of them at today's size of the van and grows with it.
# DIR/<size>/<vehicle>/ also has the render's passes and its sixteen times larger pictures, which are not kept.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
runs="$(mkdir -p "$1" && cd "$1" && pwd)"
shift
vehicles=("$@")
[ ${#vehicles[@]} -gt 0 ] || vehicles=(car police_car delivery_van delivery_truck fire_truck ice_cream_van repair_van repair_van_fits)
for size in ${SIZES:-1.00 1.25 1.90}; do
    for vehicle in "${vehicles[@]}"; do
        more=(--vehicle "${vehicle%_fits}" --size "$size" --out "$runs/$size/$vehicle")
        case "$vehicle" in
            repair_van) more+=(--view west --view north) ;;
            repair_van_fits) more+=(--view west --view north --worker "$(awk "BEGIN { printf \"%.4f\", $size / 1.9 }")") ;;
        esac
        echo "$size $vehicle"
        timeout 900 blender --background --factory-startup --python-exit-code 1 --python "$here/sized.py" -- "${more[@]}" \
            >"$runs/$size-$vehicle.log" 2>&1
        "$here/keep.sh" "$runs/$size/$vehicle" "$here/models/$size/$vehicle"
    done
done
