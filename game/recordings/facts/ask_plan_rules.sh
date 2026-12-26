#!/usr/bin/env bash
# Asks the old game what the day's plan asks of the city's map, and of plans whose rows are changed as seals, walls and a
# later day change them, and writes its answers down for crates/facts/tests/old_game_plans.
#
#   game/recordings/facts/ask_plan_rules.sh                  # the small set, on one city checked in beside the tests
#   game/recordings/facts/ask_plan_rules.sh FOLDER [SEEDS]   # a large one into FOLDER, its cities with it: 24 cities
#
# Then the tests are held to it:
#
#   PLAN_RULES=FOLDER cargo test --release -p facts --features base/old-game-angles --test old_game_plans
#
# Godot is started once, without a window; GODOT names it, `godot` by default. The project has to have been imported
# and its atlases baked (tools/check.sh does both); an unbaked checkout is refused.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/facts/tests/old_game_plans"

usage() { sed -n '2,13s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask_plan_rules.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
seeds="${2:-24}"
if [[ $# -gt 2 || ! "$seeds" =~ ^[1-9][0-9]*$ ]]; then
    usage >&2
    exit 2
fi
"$root/tools/bake-atlases.sh" --check
if [[ $# -eq 0 ]]; then
    folder="$(mktemp -d)"
    trap 'rm -rf "$folder"' EXIT
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/facts/ask_plan_rules.gd -- \
        "$folder" 4242 1 0
    cp "$folder/rules.answers" "$small/rules.answers"
else
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/facts/ask_plan_rules.gd -- \
        "$folder" 1 "$seeds" 1
    (cd "$folder" && sha256sum -- rules.answers)
fi
