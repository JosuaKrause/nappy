#!/usr/bin/env bash
# 40 cities and 200 planned days, in parts of five cities (about a minute), one part at a time.
#   cities.sh <checkout> <arm-name> <out-dir>    (the checkout holds tests/probes/zz_db_cities.gd)
if [[ $# -ne 3 || "$1" == "-h" || "$1" == "--help" ]]; then sed -n '2,3p' "$0"; exit 2; fi
for from in 0 5 10 15 20 25 30 35; do
  f="$3/$2-$(printf %03d $from).txt"
  s=$(date +%s)
  (cd "$1" && DB_FROM=$from DB_COUNT=5 timeout 420 ./tools/test.sh probes/zz_db_cities.gd > "$f" 2>&1)
  echo "$2 from $from rc=$? wall=$(($(date +%s)-s))s load=$(cut -d' ' -f1 /proc/loadavg)"
done
