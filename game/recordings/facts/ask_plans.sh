#!/usr/bin/env bash
# Asks the old game what a plan of an event, the ground of its body and the rules of placing answer, on generated
# cities, and writes its answers down for crates/facts/tests/old_game_plans.
#
#   game/recordings/facts/ask_plans.sh                   # the small set, checked in beside the tests: 2 cities, 30 plans each
#   game/recordings/facts/ask_plans.sh FOLDER            # the large one into FOLDER: 20 cities, 1500 plans each
#
# Then the tests are held to the large one (the path in full):
#
#   PLAN_ANSWERS=FOLDER/plans-20-1500.txt cargo test --release -p facts --features base/old-game-angles --test old_game_plans
#
# Its checksum is plans.sha256. Godot is started once, without a window; GODOT names it, `godot` by default. The project
# has to have been imported and its atlases baked (tools/check.sh does both); an unbaked checkout is refused.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/facts/tests/old_game_plans"

usage() { sed -n '2,13s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask_plans.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
if [[ $# -gt 1 ]]; then
    usage >&2
    exit 2
fi
"$root/tools/bake-atlases.sh" --check
if [[ $# -eq 0 ]]; then
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/facts/ask_plans.gd -- \
        "$small/answers.txt" 2 30
else
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/facts/ask_plans.gd -- \
        "$folder/plans-20-1500.txt" 20 1500
    (cd "$folder" && sha256sum -- plans-20-1500.txt)
fi
