#!/usr/bin/env bash
# Asks the old game what the blocks, the parks, the tutorial's ground and the fixtures answer, and writes its answers
# down for crates/facts/tests/old_game_blocks.rs.
#
#   game/recordings/facts/ask_blocks.sh                             # the small set, which stands beside the tests
#   game/recordings/facts/ask_blocks.sh FOLDER [SEEDS] [INVENTED]    # a large one into FOLDER: 20 seeds and 200 invented
#
# Then the tests are held to it:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p facts --features base/old-game-angles --test old_game_blocks
#
# Godot is started once, without a window; GODOT names it, `godot` by default. The project has to have been imported
# and its atlases baked (tools/check.sh does both), since the trees' sizes come from them.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/facts/tests/old_game_blocks/answers"

usage() { sed -n '2,13s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask_blocks.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
seeds="${2:-20}"
invented="${3:-200}"
if [[ $# -gt 3 || ! "$seeds" =~ ^[1-9][0-9]*$ || ! "$invented" =~ ^[0-9]+$ ]]; then
    usage >&2
    exit 2
fi
size="large"
if [[ $# -eq 0 ]]; then
    folder="$small"
    size="small"
    seeds=1
    invented=2
    mkdir -p "$folder"
else
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
fi

# In an unbaked checkout trees and other things have no body, silently, and what is written down is wrong.
if [[ ! -f "$root/assets/atlases/baked/bake_manifest.json" ]]; then
    echo "ask_blocks.sh: the atlases are not baked; run tools/bake-atlases.sh first" >&2
    exit 1
fi

"${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/facts/ask_blocks.gd -- \
    "$folder" "$seeds" "$invented" "$size"
(cd "$folder" && sha256sum -- *.answers)
