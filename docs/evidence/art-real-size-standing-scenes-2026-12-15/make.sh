#!/usr/bin/env bash
# Makes the clips and the contact sheet of this folder again, from nothing but the repository and Blender.
#   make.sh DIR [clip...]    from the repository root; DIR is a fresh folder outside the repository
#   clips: delivery-van boxy-delivery-truck ice-cream-truck repair-van moving-vans backing-truck crashed-cars
#          burnt-out-cars contact-sheet (all of them without one)
#   BLENDER=path/to/blender make.sh ...    another Blender than the one on the PATH
#
# It fetches the folders of the models that are on other pull requests into the checkout, where they are left
# untracked, and the modelled parent into DIR/people; renders what the clips asked for into DIR/renders; and writes the
# clips into this folder.
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,10s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
out="$(mkdir -p "$1" && cd "$1" && pwd)"
shift
clips=("$@")
declare -A needs=(
    [delivery-van]=vans [boxy-delivery-truck]=vans [ice-cream-truck]=vans [repair-van]=repair
    [moving-vans]=moving [backing-truck]=backing [crashed-cars]=wrecks [burnt-out-cars]=wrecks
    [contact-sheet]="vans repair moving backing wrecks"
)
for clip in "${clips[@]}"; do
    [ -n "${needs[$clip]:-}" ] || { echo "make.sh: no clip called $clip" >&2; exit 2; }
done

# The pull request, its head when this folder was made, and the folder of it that is used.
fetched=(
    "2339 d9c883c7bc3cf34c782a50af68561f2fd5e5299b docs/evidence/how-big-the-vehicles-are-2026-12-14"
    "2338 fc6dd6063c8b0d938143e09889913948149921f4 docs/evidence/sizes-at-example-places-2026-12-14"
    "2318 44c0cfc125c2e5825df3dbec382a6011f42149ab docs/evidence/rosy-kestrel-ice-cream-van-2026-12-14"
    "2316 e335d214ff29deeabb490158e5990558630d72f7 docs/evidence/quiet-bunny-sewer-repair-van-2026-12-14"
    "2327 a390b1ac7896592647c84bc721f20b345a2616d9 docs/evidence/brisk-toad-blender-moving-vans-2026-12-14"
    "2328 8bb302d3cb61d7ef47bd9bd081af083aee35eb55 docs/evidence/brisk-toad-blender-backing-truck-2026-12-14"
    "2311 f621193215d8033b88fb98d00eb4f334bc0c5b66 art/illustrated/mother art/illustrated/stroller"
)
for line in "${fetched[@]}"; do
    read -r number commit paths <<<"$line"
    git cat-file -e "$commit^{commit}" 2>/dev/null || git fetch -q origin "refs/pull/$number/head"
    # shellcheck disable=SC2086 # the paths are words
    if [ "$number" = 2311 ]; then
        mkdir -p "$out/people"
        git archive "$commit" $paths | tar -x -C "$out/people"
    elif [ ! -d "$paths" ]; then
        git archive "$commit" "$paths" | tar -x
    fi
done

tools/svg-preview.sh --scale 1 --out "$out/houses" \
    art/buildings/{wall,wall_base,roof,roof_edge_n,roof_edge_e,roof_edge_w,entrance_door}.svg >/dev/null
objects=()
if [ ${#clips[@]} -eq 0 ]; then
    objects=(vans moving backing repair wrecks)
else
    # shellcheck disable=SC2206 # the objects are words
    for clip in "${clips[@]}"; do objects+=(${needs[$clip]}); done
fi
mapfile -t objects < <(printf '%s\n' "${objects[@]}" measures | sort -u)
"$here/render.sh" "$out/renders" "${objects[@]}"
only=()
for clip in "${clips[@]}"; do only+=(--only "$clip"); done
uv run python "$here/clips.py" --renders "$out/renders" --houses "$out/houses" --people "$out/people" --out "$here" \
    "${only[@]}"
