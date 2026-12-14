#!/bin/bash
# prepare.sh REPO HEIGHTS STREETS OUT: copies this project to OUT with the baked atlas pages of REPO, the
# car's heights from car_heights.py and every street the count wrote down, which are not kept here.
set -euo pipefail
[ $# -eq 4 ] || { sed -n 2,3p "$0"; exit 2; }
mkdir -p "$4/data"
cp "$(dirname "$0")"/*.{gd,tscn,gdshader,godot,cfg} "$4/"
for page in "$1"/assets/atlases/baked/*.png; do cp "$page" "$4/data/$(basename "$page" .png).bin"; done
cp "$1/assets/atlases/baked/regions.json" "$4/data/"
for high in "$2"/*.png; do cp "$high" "$4/data/$(basename "$high" .png).bin"; done
cp "$3"/*.street.json "$4/data/"
for ground in "$3"/*.ground.png; do cp "$ground" "$4/data/$(basename "$ground" .png).bin"; done
