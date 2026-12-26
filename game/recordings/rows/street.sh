#!/usr/bin/env bash
# Asks the old game what stands and burns in the street, and writes its answers down for the test of that in `rows`.
#
#   game/recordings/rows/street.sh           # writes game/crates/rows/tests/street_answers.txt
#
# Then `tools/game.sh test rows old_game_street` holds the new game to it. Godot is started once, without a window; GODOT names it,
# `godot` by default. The project has to have been imported.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
out="$root/game/crates/rows/tests/street_answers.txt"

usage() { sed -n '2,8s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    "") ;;
    *) echo "street.sh: unknown argument: $1" >&2; usage >&2; exit 2 ;;
esac

mkdir -p "$(dirname "$out")"
"${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/rows/street.gd -- "$out"
(cd "$(dirname "$out")" && sha256sum -- "$(basename "$out")" && wc -l < "$(basename "$out")")
