#!/usr/bin/env bash
# Lists every line under src/ that measures a length between two places or advances a place by a
# speed, comments left out: what the rule's "every reader" table is sorted from.
# Usage: readers.sh <checkout>   (prints file:line:text)
set -euo pipefail
cd "$1"
rg -n 'distance_to\(|distance_squared_to\(|\.length\(\)|\.length_squared\(\)|move_toward\(|direction_to\(|limit_length\(|\* *delta|delta *\*' src -g '*.gd' \
  | rg -v '^[^:]+:[0-9]+:\s*#' | sort
