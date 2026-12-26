#!/usr/bin/env bash
# Asks the old game what its streets, its lanes and whoever moves on them answer, and writes its answers down for
# crates/facts/tests/the_streets.
#
#   game/recordings/facts/ask_streets.sh                          # the small set, which stands beside the tests
#   game/recordings/facts/ask_streets.sh FOLDER [SEEDS] [CASES]   # a large one into FOLDER: 24 seeds, 200 cases
#
# Then the tests are held to it:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p facts --features base/old-game-angles --test the_streets
#
# `large-streets.sha256` beside this file has the checksums of the large set. Godot is started once, without a window;
# GODOT names it, `godot` by default. The project has to have been imported and its atlases baked (tools/check.sh
# does both), since the cities it writes take their trees' sizes from them; without baked atlases it refuses.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/facts/tests/old_game/answers"

usage() { sed -n '2,14s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask_streets.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
seeds="${2:-24}"
cases="${3:-200}"
if [[ $# -gt 3 || ! "$seeds" =~ ^[1-9][0-9]*$ || ! "$cases" =~ ^[1-9][0-9]*$ ]]; then
    usage >&2
    exit 2
fi
if ! "$root/tools/bake-atlases.sh" --check >/dev/null; then
    echo "ask_streets.sh: the atlases are not baked; run tools/bake-atlases.sh first" >&2
    exit 1
fi
if [[ $# -eq 0 ]]; then
    folder="$small"
    first=4242
    seeds=1
    cases=12
    mkdir -p "$folder"
else
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    first=1
fi

"${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/facts/streets.gd -- \
    "$folder" "$first" "$seeds" "$cases"
(cd "$folder" && sha256sum -- streets.answers city-*.json)
