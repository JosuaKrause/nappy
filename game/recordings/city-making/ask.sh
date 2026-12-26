#!/usr/bin/env bash
# Makes cities in the old game and writes every try down for crates/city-making/tests/old_game.rs (making.gd beside this
# says what a line holds).
#
#   game/recordings/city-making/ask.sh             # the small set, which stands beside the test
#   game/recordings/city-making/ask.sh FILE        # the large one, into FILE, which must not be there
#
# Everything is made twice, and written down only when both times give the same. The checksum of the large set goes to
# large.sha256 beside this script. The large set is the 200 seeds of tests/test_generator.gd on the game's sizes, 24 on each
# of five others, and the pinned city of every authored scene. Then the test is held to it, in game/:
#
#   OLD_GAME_ANSWERS=FILE cargo test --release -p city-making --test old_game
#
# Godot is started twice without a window; GODOT names it, `godot` by default. The project has to have been imported and its
# sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/city-making/tests/answers/small.lines"

usage() { sed -n '2,16s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
if [[ $# -gt 1 ]]; then
    usage >&2
    exit 2
fi
size=small
file="$small"
if [[ $# -eq 1 ]]; then
    size=large
    file="$1"
    if [[ -e "$file" ]]; then
        echo "ask.sh: $file is there already" >&2
        exit 2
    fi
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-city-making.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    echo "== the $time time"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/city-making/ask.gd -- \
        "$asked/$time" "$size" --no-save 2>&1 | tee "$asked/$time.log"
    if grep -qE '^(SCRIPT )?ERROR' "$asked/$time.log" || [[ ! -s "$asked/$time" ]]; then
        echo "ask.sh: the old game reported an error; nothing was written down" >&2
        exit 1
    fi
done
if ! cmp "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$(dirname "$file")"
cp "$asked/first" "$file"
if [[ $size == large ]]; then
    echo "$(sha256sum <"$file" | cut -c1-64)  large" >"$here/large.sha256"
fi
echo "ask.sh: $(wc -l <"$file") tries in $file"
