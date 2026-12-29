#!/usr/bin/env bash
# Asks the old game what its touch controls make of fingers, the mouse and keys, and writes it down for the tests of `controls`.
#
#   game/recordings/controls/ask.sh                    # the small set, which stands beside the tests
#   game/recordings/controls/ask.sh FOLDER [SESSIONS]  # a large one into FOLDER, 4000 sessions by default
#
# A session is one set of controls and forty things that happen to it; the answer to each is what her step reads. It is
# asked twice and kept only when both answers are the same. Then the tests are held to it; `large.sha256` beside this file is
# the sum of the large one:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p controls
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to have been imported.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

usage() { sed -n '2,14s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
sessions="${2:-4000}"
if [[ $# -gt 2 || ! "$sessions" =~ ^[1-9][0-9]*$ ]]; then
    usage >&2
    exit 2
fi
if [[ $# -eq 0 ]]; then
    folder="$root/game/crates/controls/tests/old_game"
    sessions=150
else
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
fi
if [[ ! -d "$root/.godot/imported" ]]; then
    echo "ask.sh: this checkout was never imported; run tools/check.sh first" >&2
    exit 1
fi

ask() {
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/controls/ask.gd -- --no-save "$1" "$sessions"
    [[ -s "$1" ]] || { echo "ask.sh: the old game wrote nothing" >&2; exit 1; }
}
ask "$folder/controls.answers"
ask "$folder/again.unfinished"
if ! cmp "$folder/controls.answers" "$folder/again.unfinished"; then
    echo "ask.sh: two runs differ, so neither counts" >&2
    exit 1
fi
rm "$folder/again.unfinished"
(cd "$folder" && sha256sum controls.answers)
