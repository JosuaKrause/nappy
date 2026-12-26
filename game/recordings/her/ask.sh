#!/usr/bin/env bash
# Walks her through the old game with held keys and writes down where she, her camera and the baby's meters are at each
# step, for crates/the-game/tests/her_walks.
#
#   game/recordings/her/ask.sh
#
# It is asked twice, and written down only when both answers are the same. Then the tests are held to it, in game/, with
# the angles of the machine that answered:
#
#   cargo test -p the-game --features base/old-game-angles --test her_walks
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to have been imported and its
# sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
answers="$root/game/crates/the-game/tests/her_walks/answers"

usage() { sed -n '2,13s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    "") ;;
    *) echo "ask.sh: unknown argument: $1" >&2; usage >&2; exit 2 ;;
esac

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-her.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    # A tick a frame, however fast the machine is.
    "${GODOT:-godot}" --headless --fixed-fps 30 --path "$root" --script res://game/recordings/her/ask.gd -- \
        "$asked/$time" --no-save
    [[ -s "$asked/$time/walks.answers" ]] || { echo "ask.sh: the old game answered nothing" >&2; exit 1; }
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$answers"
cp "$asked/first"/* "$answers/"
echo "ask.sh: $(wc -l < "$answers/walks.answers") lines in $answers"
