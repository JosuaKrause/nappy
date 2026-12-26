#!/usr/bin/env bash
# Asks the old game what the days, the run's settings, the tutorial, the resistance's steps and the texts of
# `rows` answer, and writes its answers down for the tests of that crate.
#
#   game/recordings/rows/days.sh           # into game/crates/rows/tests/old_game_days/, where the tests read them
#   game/recordings/rows/days.sh FOLDER    # into FOLDER, to compare two runs
#
# Godot is started once, without a window; GODOT names it, `godot` by default. The project has to have been imported.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

usage() { sed -n '2,8s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "days.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
if [[ $# -gt 1 ]]; then
    usage >&2
    exit 2
fi
folder="${1:-$root/game/crates/rows/tests/old_game_days}"
mkdir -p "$folder"
folder="$(cd "$folder" && pwd)"

"${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/rows/days.gd -- "$folder/answers.txt"
(cd "$folder" && sha256sum -- answers.txt)
