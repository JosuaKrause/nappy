#!/bin/bash
# Interleaved headless laps of the cyclist's asks, main against head, machine-quiet beside each run.
#   measure.sh MAIN_ROOT HEAD_ROOT NEW_SCRATCH_DIR     (GODOT=<engine executable>)
# Both roots are clean detached checkouts of the two revisions, each with lap.patch applied
# (`git apply lap.patch`, never committed) and imported once (tools/check.sh). Run from a checkout
# that has tools/machine-quiet.py. Rounds alternate which tree runs first.
set -euo pipefail
MAIN_ROOT=$(cd "$1" && pwd); HEAD_ROOT=$(cd "$2" && pwd); OUT=$3
GODOT=${GODOT:?set GODOT to the engine executable}
[ -e "$OUT" ] && { echo "$OUT exists" >&2; exit 1; }
mkdir -p "$OUT"
n=0
for round in 1 2; do
  for sc in 10:67 10:4242 11:67 14:4242 12:4242; do
    day=${sc%%:*}; seed=${sc##*:}
    if [ "$round" = 1 ]; then order="main head"; else order="head main"; fi
    for tree in $order; do
      if [ "$tree" = main ]; then root=$MAIN_ROOT; else root=$HEAD_ROOT; fi
      label=$(printf "%02d-day%s-seed%s-%s-r%s" "$n" "$day" "$seed" "$tree" "$round"); n=$((n+1))
      uv run python tools/machine-quiet.py --record "$OUT/$label.before.json" >/dev/null 2>&1 || true
      "$GODOT" --headless --path "$root" -- --seed "$seed" --day "$day" --route mark,task,calm,home \
        --invincible --no-title --no-focus-pause --no-save --after 300 > "$OUT/$label.log" 2>&1
      uv run python tools/machine-quiet.py --record "$OUT/$label.after.json" >/dev/null 2>&1 || true
    done
  done
done
# The asks: grep '\[SPIKE\] due.sited' $OUT/*.log   (microseconds, the physics tick, the row, whether it found no place)
# The run log lines: the file named by each log's "[Telemetry]" line, kinds contact, roll and ahead.
