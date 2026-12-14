#!/usr/bin/env bash
# Copies what compose.py reads of one render: the game's pictures, their shadows and the report.
#   keep.sh RENDER FOLDER
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,3s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
mkdir -p "$2/shadow"
cp "$1/report.json" "$2/"
cp "$1"/shadow/*.png "$2/shadow/"
for picture in "$1"/*.png; do
    case "$(basename "$picture")" in
        car_*) ;;
        *_body.png | *_wheels.png) continue ;;
    esac
    cp "$picture" "$2/"
done
