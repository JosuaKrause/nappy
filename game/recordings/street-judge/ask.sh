#!/usr/bin/env bash
# Asks the old game what the street's judge answers in whole dawns, every question in the order asked with its verdict and
# room, and writes it down for crates/street-judge/tests/old_game.
#
#   game/recordings/street-judge/ask.sh             # the small set, which stands beside the tests
#   game/recordings/street-judge/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# The large set is ten dawns of three played runs: days 1, 5, 9 and 14 of the city 4242, 3, 7 and 13 of 4245, and 2, 8 and
# 12 of 4247 on streets of other sizes. The small set is a few questions of each kind of two of them, and every question
# of the escape's city of 4242, whose file is named by the day the escape counts as. Everything is asked twice, and
# written down only when both answers are the same. The checksums of the large set go to large.sha256 beside this script.
# Then the tests are held to it, in game/:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p street-judge --test old_game --features base/old-game-angles
#
# Godot is started without a window, once each time; GODOT names it, `godot` by default. The project has to have been
# imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/street-judge/tests/old_game/answers"

usage() { sed -n '2,17s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
if [[ $# -gt 1 ]]; then
    usage >&2
    exit 2
fi
if [[ $# -eq 0 ]]; then
    size=small
    folder="$small"
else
    size=large
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    if [[ -n "$(ls -A "$folder")" ]]; then
        echo "ask.sh: $folder is not empty" >&2
        exit 2
    fi
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-street-judge.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/street-judge/ask.gd -- "$asked/$time" "$size" --no-save \
        2>&1 | tee "$asked/$time.log"
    # A script that stops on an error still ends with 0, so the last file is asked for by name.
    if [[ ! -s "$asked/$time/done" ]] || grep -q "SCRIPT ERROR" "$asked/$time.log"; then
        echo "ask.sh: the old game did not answer everything; nothing was written down" >&2
        exit 1
    fi
    rm "$asked/$time/done"
done
if ! diff -rq "$asked/first" "$asked/second" >&2; then
    diff -r "$asked/first" "$asked/second" | cut -c1-600 | head -n 8 >&2
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$folder"
cp "$asked/first"/* "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/large.sha256"
fi
echo "ask.sh: $(ls "$folder" | wc -l) files in $folder"
