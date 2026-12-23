#!/usr/bin/env bash
# The walk from her door to calm ground, timed in the game: --route calm --invincible, the two arms
# alternating, one Godot at a time. Day 1 is the lesson walk (the tutorial park is the only calm she can
# reach); day 3 is the first free day.
#   door.sh <before-checkout> <now-checkout> <out-dir> "<days>" "<seeds>"
if [[ $# -ne 5 || "$1" == "-h" || "$1" == "--help" ]]; then sed -n '2,5p' "$0"; exit 2; fi
mkdir -p "$3"
for seed in $5; do for day in $4; do for arm in before now; do
  tree="$1"; [[ $arm == now ]] && tree="$2"
  data="$HOME/.local/share/$(sed -n 's/.*custom_user_dir_name="\(.*\)"/\1/p' "$tree/override.cfg")"
  mark="$3/.mark"; touch "$mark"
  timeout 420 godot --headless --fixed-fps 60 --path "$tree" -- --day "$day" --seed "$seed" --route calm \
    --no-save --no-title --invincible > "$3/.stdout" 2>&1
  log=$(find "$data/telemetry" -path "*rig-*-seed$seed-*/run.log" -newer "$mark" 2>/dev/null | while read -r f; do
    grep -q "^day $day " "$f" && echo "$f"; done | tail -1)
  [[ -n $log ]] && cp "$log" "$3/door-$arm-d$day-s$seed.log"
  echo "$arm day $day seed $seed $(grep -o "reached 'calm' at [0-9.]*s (day time), [0-9]*px walked" "$3/door-$arm-d$day-s$seed.log" 2>/dev/null | head -1)" | tee -a "$3/progress.txt"
done; done; done
