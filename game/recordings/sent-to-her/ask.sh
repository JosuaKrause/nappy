#!/usr/bin/env bash
# Asks the old game in what order each day hands her what it owes, and writes its answers down beside the tests of
# the-event-manager (src/sent_to_her/queue/old_game.answers).
#
#   game/recordings/sent-to-her/ask.sh             # two seeds a day, which are checked in
#   game/recordings/sent-to-her/ask.sh FILE SEEDS  # so many seeds a day, into FILE; its checksum goes to large.sha256
#
# Everything is asked twice, and written down only when both answers are the same. The tests are then held to the large one:
#
#   SENT_TO_HER_ANSWERS=FILE tools/game.sh test the-event-manager old_game
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to have been imported
# (tools/check.sh does it). No picture is read, so its sheets need not be baked.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/the-event-manager/src/sent_to_her/queue/old_game.answers"

usage() { sed -n '2,14s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
case $# in
    0) file="$small"; seeds=2 ;;
    2) file="$1"; seeds="$2" ;;
    *) usage >&2; exit 2 ;;
esac
if [[ ! "$seeds" =~ ^[1-9][0-9]*$ ]]; then
    echo "ask.sh: SEEDS is a whole number above 0, not: $seeds" >&2
    exit 2
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-sent-to-her.XXXXXX")"
trap '[[ -d "$asked" ]] && rm -rf -- "$asked"' EXIT
for time in first second; do
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/sent-to-her/ask.gd -- \
        "$asked/$time" "$seeds"
done
if [[ ! -s "$asked/first" ]] || ! cmp "$asked/first" "$asked/second"; then
    echo "ask.sh: no answer, or another one the second time; nothing was written down" >&2
    exit 1
fi
cp "$asked/first" "$file"
if [[ $# -eq 2 ]]; then
    echo "$(sha256sum < "$file" | cut -d' ' -f1)  queue-of-$seeds-seeds" > "$here/large.sha256"
fi
echo "ask.sh: $(wc -l < "$file") lines in $file"
