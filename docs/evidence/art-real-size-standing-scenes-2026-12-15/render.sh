#!/usr/bin/env bash
# Renders every picture the clips are put together from, at today's size (1.00) and at real size (1.90).
#   render.sh DIR [object...]    from the repository root; DIR is a folder outside the repository
#   objects: vans moving backing repair wrecks measures (all of them without one)
#   BLENDER=path/to/blender render.sh ...    another Blender than the one on the PATH
#
# The folders of the models on other branches have to be in the checkout first (make.sh fetches them), and the two size
# studies, which are on main (a checkout made without docs/evidence/ lacks them).
# Under DIR it writes <size>/<object>/ for each, as the scripts that render them lay it out, and measures.json.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,9s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
evidence="$(dirname "$here")"
out="$(mkdir -p "$1" && cd "$1" && pwd)"
shift
objects=("$@")
[ ${#objects[@]} -gt 0 ] || objects=(vans moving backing repair wrecks measures)
for object in "${objects[@]}"; do
    case "$object" in vans | moving | backing | repair | wrecks | measures) ;;
        *) echo "render.sh: no object called $object" >&2; exit 2 ;;
    esac
done
sized="$evidence/how-big-the-vehicles-are-2026-12-14/sized.py"
behind="$evidence/sizes-at-example-places-2026-12-14/hole_behind.py"
standing="$here/standing.py"
for script in "$sized" "$behind"; do
    [ -f "$script" ] || { echo "render.sh: $script is missing from the checkout" >&2; exit 2; }
done
# How far the repair van's worker is in his hole, in the pixels of somebody of the crowd (he is 41.5 high): from the
# hat alone over the rim to out to the hips.
DEPTHS=(38 34 30 26 22 18 14)

run() { # run LOG SCRIPT ARGS...: one Blender with no window, its output into LOG
    local log="$1" script="$2"
    shift 2
    echo "${log#"$out"/}"
    timeout 900 "${BLENDER:-blender}" --background --factory-startup --python-exit-code 1 --python "$script" -- "$@" \
        >"$log" 2>&1 || { echo "render.sh: failed, see $log" >&2; exit 1; }
}

for object in "${objects[@]}"; do
    for size in 1.00 1.90; do
        at="$out/$size"
        mkdir -p "$at"
        case "$object" in
            vans)
                for name in delivery_van delivery_truck ice_cream_van; do
                    run "$at/$name.log" "$sized" --vehicle "$name" --size "$size" --out "$at/$name"
                done ;;
            moving)
                run "$at/moving_van.log" "$standing" --vehicle moving_van --size "$size" \
                    --out "$at/moving_van" ;;
            backing)
                run "$at/backing_truck-0.log" "$standing" --vehicle backing_truck --size "$size" --view west \
                    --out "$at/backing_truck/roll_0"
                for roll in 1 2; do
                    run "$at/backing_truck-$roll.log" "$standing" --vehicle backing_truck --size "$size" --view west \
                        --roll "$roll" --out "$at/backing_truck/roll_$roll"
                done ;;
            repair)
                # The worker the van has room for: as big as the crowd at real size, and 1/1.9 of that at today's.
                worker="$(awk "BEGIN { printf \"%.4f\", $size / 1.9 }")"
                if [ "$size" = 1.90 ]; then
                    # The ground the van and its site take, so that clips.py keeps all of it off the curb.
                    for variant in beside behind; do
                        run "$at/repair_site_$variant.log" "$here/site_ground.py" --variant "$variant" \
                            --out "$at/repair_site_$variant.json"
                    done
                fi
                for depth in "${DEPTHS[@]}"; do
                    if [ "$size" = 1.00 ]; then
                        run "$at/repair_van-$depth.log" "$sized" --vehicle repair_van --size "$size" --view west \
                            --view north --worker "$worker" --depth "$depth" --out "$at/repair_van/depth_$depth"
                    else
                        run "$at/repair_van-$depth.log" "$sized" --vehicle repair_van --size "$size" --view west \
                            --worker "$worker" --depth "$depth" --out "$at/repair_van/depth_$depth"
                        # On a street running up the hole is behind the van (`sizes-at-example-places-2026-12-14`).
                        run "$at/repair_van_behind-$depth.log" "$behind" --worker "$worker" --depth "$depth" \
                            --out "$at/repair_van_behind/depth_$depth"
                    fi
                done ;;
            wrecks)
                for name in crashed_cars burnt_out_cars; do
                    run "$at/$name.log" "$standing" --vehicle "$name" --size "$size" --out "$at/$name"
                done ;;
            measures)
                if [ "$size" = 1.00 ]; then
                    run "$out/measures.log" "$standing" --vehicle measures --out "$out"
                fi ;;
        esac
    done
done
