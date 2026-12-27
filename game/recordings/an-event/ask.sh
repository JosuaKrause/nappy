#!/usr/bin/env bash
# Asks the old game how its events live on open ground, and writes the answers down for the crate's tests.
#
# usage: game/recordings/an-event/ask.sh [large|drives|drives-large|walks]
#
# The old game is asked twice and the answers are written only when both are the same: one event of each sort to
# game/crates/an-event/tests/old_game/small.txt, and with `large` every row that does not drive, whose
# checksum is large.sha256 beside this script and which is not checked in. The answers are lines of words, every number
# by its bits: 16 hex digits for a float, 8 for each part of a place.
# `drives` asks how the vehicles drive on drawn streets, three rows of them to drives.txt there; `drives-large` every row that
# drives, every step by itself, whose checksum is drives-large.sha256.
# To hold the core to the old game's bits, and to the large set where FILE names it (OLD_GAME_DRIVES for the vehicles'):
#
#   OLD_GAME_ANSWERS=FILE cargo test --release -p an-event --features base/old-game-angles,an-event/old-game-angles old_game
#
# Godot is found as `godot` or as GODOT names it; run it through the machine's gate where there is one. The
# checkout's sheets have to be baked (tools/check.sh does it).
#
# flags: --help, -h
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
answers="$root/game/crates/an-event/tests/old_game"
set_of="small"

usage() { sed -n '2,22s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    "") ;;
    large|drives|drives-large|walks) set_of="$1" ;;
    *) echo "ask.sh: unknown argument: $1" >&2; usage >&2; exit 2 ;;
esac

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-an-event.XXXXXX")"
trap 'rm -rf "${asked:?}"' EXIT

for time in first second; do
    echo "== the $set_of set, the $time time"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/an-event/ask.gd -- \
        "$set_of" "$asked/$time.txt" --no-save
    test -s "$asked/$time.txt"
done

if ! cmp "$asked/first.txt" "$asked/second.txt"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi

mkdir -p "$answers"
cp "$asked/first.txt" "$answers/$set_of.txt"
if [[ "$set_of" = *large ]]; then
    (cd "$answers" && sha256sum "$set_of.txt") > "$here/$set_of.sha256"
fi
echo "ask.sh: $(du -sh "$answers/$set_of.txt" | cut -f1) in $answers/$set_of.txt"
