#!/usr/bin/env bash
# The crowd's load and the ground's decay walked on each kind of ground (a copy of tests/probes/m117_decay.gd
# whose days come from DB_DAYS), one day at a time, the two arms alternating.
#   decay.sh <before-checkout> <now-checkout> <out-dir> "<days>"
if [[ $# -ne 4 || "$1" == "-h" || "$1" == "--help" ]]; then sed -n '2,4p' "$0"; exit 2; fi
for day in $4; do for arm in before now; do
  tree="$1"; [[ $arm == now ]] && tree="$2"
  s=$(date +%s)
  (cd "$tree" && DB_DAYS=$day timeout 900 ./tools/test.sh probes/zz_db_decay.gd > "$3/decay-$arm-d$day.txt" 2>&1)
  echo "$arm day $day rc=$? wall=$(($(date +%s)-s))s load=$(cut -d' ' -f1 /proc/loadavg)"
done; done
