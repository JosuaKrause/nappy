#!/usr/bin/env bash
# Asks the old game how it cuts shade, draws a caret and eases a halo, and writes its answers beside the tests of `paint`.
#
#   game/recordings/paint/ask.sh
#
# It asks twice and writes nothing where the two differ. No picture is read, so the sheets need not be baked, but the
# project has to have been imported. Godot is started without a window; GODOT names it, `godot` by default.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
usage() { sed -n '2,7s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }
case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    "") ;;
    *) echo "ask.sh: takes no argument: $1" >&2; usage >&2; exit 2 ;;
esac
folder="$(mktemp -d)"
trap 'rm -rf "$folder"' EXIT
for run in one two; do
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/paint/ask.gd -- "$folder/$run"
done
cmp "$folder/one" "$folder/two"
cp "$folder/one" "$root/game/crates/paint/tests/old_game/paint.answers"
