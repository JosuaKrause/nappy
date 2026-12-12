#!/bin/bash
# gentle-badger design probes: runs tests/probes/walk_thoughts_by_seed.gd (with experiments-gentle-badger.patch applied
# to the worktree) over the gates' 450 seeds of day 1, one Godot at a time.
#   chain.sh <worktree> <out dir> <variant>:<modes> [<variant>:<modes> ...]
# variant: base (EXP_QUIET unset), box3, route. modes: a WALK_MODES list, e.g. HIS or LINE,CROSSING,HIS.
set -u
wt="$1"; out="$2"; shift 2
cd "$wt" || exit 1
for job in "$@"; do
  variant="${job%%:*}"; modes="${job#*:}"
  quiet="$variant"; [ "$variant" = base ] && quiet=""
  tag=$(echo "$modes" | tr 'A-Z,' 'a-z-')
  for range in 1:150 1000:1149 1150:1299; do
    f="$out/d1-$variant-$tag-${range/:/-}.txt"
    echo "$(date +%H:%M:%S) start $f" >> "$out/chain.log"
    EXP_QUIET="$quiet" EXP_CORNER=diag WALK_DAY=1 WALK_MODES="$modes" WALK_SEEDS="$range" \
      tools/test.sh probes/walk_thoughts_by_seed.gd > "$f" 2>&1
    echo "$(date +%H:%M:%S) done $f exit $?" >> "$out/chain.log"
  done
done
echo "$(date +%H:%M:%S) CHAIN DONE" >> "$out/chain.log"
