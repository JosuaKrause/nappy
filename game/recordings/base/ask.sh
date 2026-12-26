#!/usr/bin/env bash
# Asks the old game what the functions of `base` answer, and writes its answers down for the tests of that crate.
#
#   game/recordings/base/ask.sh                      # the small set, which stands beside the tests
#   game/recordings/base/ask.sh FOLDER [CASES]       # a large one into FOLDER, 100000 cases of each question by default
#
# Beside the questions made up here, cities of the old game are built, one for the small set and 28 for the large, two
# for each day, and every outline their shade and their fires are cut from is written to cities.cuts with the answer.
#
# Then the tests are held to it, with the angles of the machine that answered:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p base --features old-game-angles --test old_game
#
# Godot is started once, without a window; GODOT names it, `godot` by default. The project has to have been imported.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/base/tests/old_game/answers"

usage() { sed -n '2,15s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
cases="${2:-100000}"
if [[ $# -gt 2 || ! "$cases" =~ ^[1-9][0-9]*$ ]]; then
    usage >&2
    exit 2
fi
if [[ $# -eq 0 ]]; then
    folder="$small"
    cases=40
    cities=1
    one_in=400
else
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    cities=28
    one_in=1
fi

"${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/base/ask.gd \
    -- "$folder" "$cases" "$cities" "$one_in"
(cd "$folder" && sha256sum -- *.answers *.cuts)
