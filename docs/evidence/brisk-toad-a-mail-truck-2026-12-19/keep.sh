#!/usr/bin/env bash
# Copies a finished render of the truck into this folder: its pictures, its shadows and its measures.
#   keep.sh RENDER [models|models-driven]
set -euo pipefail
case "${1:-}" in '' | -h | --help) sed -n '2,3s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
to="$here/${2:-models}/1.00/mail_truck"
mkdir -p "$to/shadow"
cp "$1"/mail_truck_*.png "$1/report.json" "$to/"
cp "$1"/shadow/mail_truck_*.png "$to/shadow/"
cp "$1/measures.json" "$here/"
