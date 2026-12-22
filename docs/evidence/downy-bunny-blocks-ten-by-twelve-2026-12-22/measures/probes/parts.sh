#!/usr/bin/env bash
# A probe over cities in parts, one Godot at a time, the two arms alternating, each part its own file.
#   parts.sh <before-checkout> <now-checkout> <out-dir> <probe-name> "<first cities>" <cities-a-part>
if [[ $# -ne 6 || "$1" == "-h" || "$1" == "--help" ]]; then sed -n '2,3p' "$0"; exit 2; fi
for from in $5; do
  for arm in before now; do
    tree="$1"; [[ $arm == now ]] && tree="$2"
    f="$3/$4-$arm-$(printf %03d "$from").txt"; s=$(date +%s)
    (cd "$tree" && DB_FROM=$from DB_COUNT=$6 timeout 600 ./tools/test.sh "probes/$4.gd" > "$f" 2>&1)
    echo "$4 $arm from $from rc=$? wall=$(($(date +%s)-s))s load=$(cut -d' ' -f1 /proc/loadavg)"
  done
done
