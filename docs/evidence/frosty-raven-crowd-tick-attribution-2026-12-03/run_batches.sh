#!/bin/bash
# Runs the crowd tick probe on batches of two trees started together, as the recorded rounds were run.
# Usage: run_batches.sh ROUND OUT_DIR "treeA treeB" ["treeC treeD" ...]
#   ROUND    a number, the r<ROUND>- prefix of the files written (a tree appears once in a round)
#   OUT_DIR  a new scratch directory (never raw/ of this folder, which holds the recorded results)
# Environment:
#   WORKTREES  the directory that holds the fr-<id> checkouts (default: <repo>/.claude/worktrees)
#   GODOT      the engine executable (tools/test.sh's own default otherwise)
# Before each batch it waits while another agent's game Godot is running, then reads the machine
# (tools/machine-quiet.py, waiting up to 30 s for quiet and carrying on) and keeps the reading, the load and the
# Godot processes at the start beside each run. Written beside each run: r<ROUND>-<tree>.log, .load,
# .machine-before.json, .machine-after.json; progress.txt gets one "batch done: <round> <a> <b> <time>" line a batch.
set -u
ROUND=$1; OUT=$2; shift 2
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(git -C "$HERE" rev-parse --show-toplevel)"
W=${WORKTREES:-$REPO/.claude/worktrees}
mkdir -p "$OUT"
for batch in "$@"; do
  for _ in $(seq 1 90); do
    n=$(pgrep -fl -i godot | grep -v -i mcp | grep -v pgrep | wc -l)
    [ "$n" -eq 0 ] && break
    sleep 20
  done
  (cd "$REPO" && uv run python tools/machine-quiet.py --wait --timeout 30 --interval 10 >/dev/null 2>&1)
  for t in $batch; do
    tag=r$ROUND-$t
    ( cd "$REPO" && uv run python tools/machine-quiet.py --record "$OUT/$tag.machine-before.json" >/dev/null 2>&1
      { date +%T; uptime; pgrep -fl -i godot | grep -v -i mcp | grep -v pgrep; } > "$OUT/$tag.load"
      s=$(date +%s)
      cd "$W/fr-$t" && ./tools/test.sh probes/m159_crowd_tick_cost.gd > "$OUT/$tag.log" 2>&1
      echo "exit=$? seconds=$(( $(date +%s) - s ))" >> "$OUT/$tag.load"
      cd "$REPO" && uv run python tools/machine-quiet.py --record "$OUT/$tag.machine-after.json" >/dev/null 2>&1
    ) &
  done
  wait
  echo "batch done: $ROUND $batch $(date +%T)" >> "$OUT/progress.txt"
done
