#!/usr/bin/env bash
# Plays day 1 on the trial's city: blocks 10 wide and 12 deep, houses at least 4 rows deep, nothing ends the day.
#
#   tools/trial.sh [HER_SPEED] [UP]     from anywhere
#
#   HER_SPEED   how fast she is beside today, 0.8 to 2 (1.35)
#   UP          how fast she goes up and down the screen beside sideways, 0.4 to 1.3 (1)
set -euo pipefail
case "${1:-}" in -h | --help) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
if [ $# -gt 2 ]; then echo "tools/trial.sh: takes two numbers at most, see --help" >&2; exit 2; fi
cd "$(dirname "$0")/.."
speed="${1:-1.35}" up="${2:-1}"
echo "her speed $speed, up and down $up of sideways"
exec tools/run.sh --day 1 --invincible --block 10x12 --house-rows 4 --up-the-screen "$up" 1 --her-speed "$speed"
