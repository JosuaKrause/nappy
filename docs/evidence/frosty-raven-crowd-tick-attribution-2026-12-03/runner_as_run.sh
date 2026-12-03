#!/bin/bash
# usage: runner.sh WT ED ROUND "treeA treeB" ...   (each batch is a pair started together)
WT=$1; ED=$2; ROUND=$3; shift 3
W=/Users/krause/workspace/nappy-claude/.claude/worktrees
for batch in "$@"; do
  # wait while any other game Godot runs (the godot-mcp server is not one)
  for i in $(seq 1 90); do
    n=$(pgrep -fl -i godot | grep -v -i mcp | grep -v pgrep | wc -l)
    [ "$n" -eq 0 ] && break
    sleep 20
  done
  cd $WT && uv run python tools/machine-quiet.py --wait --timeout 30 --interval 10 >/dev/null 2>&1
  for t in $batch; do
    tag=r$ROUND-$t
    ( cd $WT && uv run python tools/machine-quiet.py --record $ED/raw/$tag.machine-before.json >/dev/null 2>&1
      { date +%T; uptime; pgrep -fl -i godot | grep -v -i mcp | grep -v pgrep; } > $ED/raw/$tag.load
      s=$(date +%s)
      cd $W/fr-$t && ./tools/test.sh probes/m159_crowd_tick_cost.gd > $ED/raw/$tag.log 2>&1
      echo "exit=$? seconds=$(( $(date +%s) - s ))" >> $ED/raw/$tag.load
      cd $WT && uv run python tools/machine-quiet.py --record $ED/raw/$tag.machine-after.json >/dev/null 2>&1
    ) &
  done
  wait
  echo "batch done: $ROUND $batch $(date +%T)" >> $ED/raw/progress.txt
done
