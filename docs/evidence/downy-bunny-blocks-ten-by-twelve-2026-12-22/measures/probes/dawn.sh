#!/usr/bin/env bash
# The dawn's time as the game logs it ("[Main] day N started in X ms"), the two arms alternating, one Godot at a time.
#   dawn.sh <before-checkout> <now-checkout> <out-file> "<days>" "<seeds>"
if [[ $# -ne 5 || "$1" == "-h" || "$1" == "--help" ]]; then sed -n '2,3p' "$0"; exit 2; fi
for seed in $5; do for day in $4; do for arm in before now; do
  tree="$1"; [[ $arm == now ]] && tree="$2"
  load=$(cut -d' ' -f1 /proc/loadavg)
  out=$(timeout 120 godot --headless --path "$tree" --quit-after 30 -- --day "$day" --seed "$seed" --no-save --no-title 2>&1)
  day_ms=$(sed -n "s/.*day $day started in \([0-9]*\) ms.*/\1/p" <<<"$out" | head -1)
  city_ms=$(sed -n 's/.*city generated in \([0-9]*\) ms.*/\1/p' <<<"$out" | head -1)
  events=$(sed -n "s/.*day $day started in .*: \([0-9]*\) events (\([0-9]*\) live, \([0-9]*\) ahead).*/\1 \2 \3/p" <<<"$out" | head -1)
  echo "$arm day $day seed $seed dawn_ms ${day_ms:--} city_ms ${city_ms:--} events_live_ahead ${events:--} load $load" | tee -a "$3"
done; done; done
