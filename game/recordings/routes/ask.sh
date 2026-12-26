#!/usr/bin/env bash
# Asks the old game for the day's routes and the lesson walks of three cities, and writes its answers down for
# crates/routes/tests/old_game.
#
#   game/recordings/routes/ask.sh             # the small set, which stands beside the tests
#   game/recordings/routes/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# The small set holds days 0, 1, 5, 9 and 14 of the cities 4242, 17 and 90, each tree as the length and the hash of each
# of its fields. The large set holds days 0 to 14 of the same cities with each tree whole, to find what differs where a
# hash does. Everything is asked twice, and written down only when both answers are the same. The checksums of the large
# set go to large.sha256 beside this script. Then the tests are held to it, in game/:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p routes --test old_game
#
# OLD_GAME_ANSWERS takes the large set of game/recordings/facts/ask.sh as well, whose trees of 24 cities on 15 days are
# then compared. Godot is started without a window, once each time; GODOT names it, `godot` by default. The project has to
# have been imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/routes/tests/old_game/answers"

usage() { sed -n '2,19s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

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

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-routes.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/routes/ask.gd -- "$asked/$time" "$size"
    # A script that stops on an error still ends with 0, so the last file is asked for by name.
    if [[ ! -s "$asked/$time/done" ]]; then
        echo "ask.sh: the old game did not answer everything; nothing was written down" >&2
        exit 1
    fi
    rm "$asked/$time/done"
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$folder"
if [[ $size == small ]]; then
    rm -f "$small"/*
fi
cp "$asked/first"/* "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/large.sha256"
fi
echo "ask.sh: $(ls "$folder" | wc -l) files in $folder"
