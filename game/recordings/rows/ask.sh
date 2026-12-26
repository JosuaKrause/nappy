#!/usr/bin/env bash
# Asks the old game what the event rows and their pictures answer, for the tests of the crate `rows`.
#
#   game/recordings/rows/ask.sh event_rows
#
# writes game/crates/rows/tests/event_rows/answers/ and figure_boxes.json beside this script. The sheets have to be
# baked and the project imported (tools/check.sh does both). Then, on the same machine:
#
#   tools/game.sh test rows                                                  # all but the last digit of a power
#   cargo test -p rows --features old-game-angles,base/old-game-angles --test event_rows   # in game/, to the last digit
#
# Godot is started once, without a window; GODOT names it, `godot` by default.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

usage() { sed -n '2,12s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
esac
if [[ $# -ne 1 || ! -f "$here/$1.gd" ]]; then
    usage >&2
    exit 2
fi
folder="$root/game/crates/rows/tests/$1/answers"
mkdir -p "$folder"
"${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/rows/ask.gd -- "$1" "$folder"
if [[ -f "$folder/figure_boxes.json" ]]; then
    mv "$folder/figure_boxes.json" "$here/figure_boxes.json"
fi
(cd "$folder" && sha256sum -- *)
