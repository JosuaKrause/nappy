#!/usr/bin/env bash
# Days walked by the game's own rig (--route mark,task,calm,home), before and now, one Godot at a time.
#   walk_days.sh <before-checkout> <now-checkout> <out-dir> <mode: live|invincible> "<days>" "<seeds>"
# live: the meter, the events and the clock can end the day. invincible: they cannot (route times only).
# Writes <out-dir>/<mode>-<arm>-d<day>-s<seed>.log (the run's own run.log). A run already written is skipped.
set -u
if [[ $# -ne 6 || "$1" == "-h" || "$1" == "--help" ]]; then sed -n '2,5p' "$0"; exit 2; fi
before="$1"; now="$2"; out="$3"; mode="$4"; days="$5"; seeds="$6"
extra=(); [[ $mode == invincible ]] && extra=(--invincible)
mkdir -p "$out"
for seed in $seeds; do
  for day in $days; do
    for arm in before now; do
      tree="$before"; [[ $arm == now ]] && tree="$now"
      f="$out/$mode-$arm-d$day-s$seed.log"
      [[ -s $f ]] && continue
      data="$HOME/.local/share/$(sed -n 's/.*custom_user_dir_name="\(.*\)"/\1/p' "$tree/override.cfg")"
      mark="$out/.mark"; touch "$mark"; s=$(date +%s); load=$(cut -d' ' -f1 /proc/loadavg)
      timeout 420 godot --headless --fixed-fps 60 --path "$tree" -- --day "$day" --seed "$seed" \
        --route mark,task,calm,home --no-save --no-title "${extra[@]}" > "$out/.stdout" 2>&1
      rc=$?
      log=$(find "$data/telemetry" -path "*rig-*-seed$seed-*/run.log" -newer "$mark" 2>/dev/null | tail -1)
      if [[ -n $log ]]; then cp "$log" "$f"; else cp "$out/.stdout" "$f.nolog"; fi
      echo "$mode $arm day $day seed $seed rc=$rc wall=$(( $(date +%s) - s ))s load=$load errors=$(grep -c 'SCRIPT ERROR\|^ERROR' "$out/.stdout")" | tee -a "$out/progress.txt"
    done
  done
done
echo "DONE $mode"
