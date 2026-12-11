#!/bin/bash
# Runs the patched walk probe (experiments-curly-llama.patch on 648fb22c4) over the gates' three seed ranges, one Godot at a
# time, waiting while two other game Godot processes run.
#   chain.sh <worktree> <variant: diag|keep|keepown|name> <day> <modes: LINE|CROSSING,HIS> <tag> [aside px] [react s] [seeds...]
# With no seeds: 1:150 1000:1149 1150:1299. Output: runs/d<day>-<tag>-<variant>-<seeds>.txt beside this script (NAME=<word>
# in the environment names the file's last part for a seed list too long to be one).
set -u
WT="$1"; VARIANT="$2"; DAY="$3"; MODES="$4"; TAG="$5"; ASIDE="${6:-}"; REACT="${7:-}"
shift 7 2>/dev/null || shift $#
HERE="$(cd "$(dirname "$0")" && pwd)"
RANGES=("$@")
[ ${#RANGES[@]} -eq 0 ] && RANGES=(1:150 1000:1149 1150:1299)
for range in "${RANGES[@]}"; do
  while [ "$(pgrep -f 'Contents/MacOS/Godot' | wc -l)" -ge 2 ]; do sleep 20; done
  name="${NAME:-$(echo "$range" | tr ':,' '-_' | cut -c1-40)}"
  out="$HERE/runs/d$DAY-$TAG-$VARIANT-$name.txt"
  ( cd "$WT" && EXP_CORNER="$VARIANT" WALK_DAY="$DAY" WALK_MODES="$MODES" WALK_SEEDS="$range" \
      WALK_ASIDE="$ASIDE" WALK_REACT="$REACT" tools/test.sh probes/walk_thoughts_by_seed.gd > "$out" 2>&1 )
  echo "$(date +%H:%M:%S) $out exit $? $(grep -c '^SHOWS' "$out") walks" >> "$HERE/runs/chain.log"
done
