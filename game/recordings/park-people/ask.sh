#!/usr/bin/env bash
# Asks the old game about the people in the parks and writes its answers down for crates/park-people/src/old_game.rs.
#
#   game/recordings/park-people/ask.sh             # the small set, which stands beside the tests
#   game/recordings/park-people/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# The small set holds cities 4242, 4244 and 4247 on days 1, 5, 9 and 14, every picture a person can be drawn with, 60
# clocks and half a minute of each child walking out of a park; the large one eight cities on all 14 days, each stepped,
# 3,000 clocks and two minutes of each child. Everything is asked twice, and written down only when both answers are the
# same. The checksums of the large set go to large.sha256 beside this script. Then the tests are held to it, in game/,
# with the angles of the machine that answered:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p park-people --features base/old-game-angles old_game
#
# Godot is started without a window, once for each subject and time; GODOT names it, `godot` by default. The project has
# to have been imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/park-people/tests/old_game/answers"
# The small set of `facts` holds the files of these cities already, written by the same writer.
of_facts="$root/game/crates/facts/tests/old_game/answers"

subjects=(looks clocks days leavers)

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

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-park-people.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    for subject in "${subjects[@]}"; do
        echo "== $subject, the $time time"
        log="$asked/$time-$subject.log"
        "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/park-people/ask.gd -- \
            --no-save "$subject" "$asked/$time" "$size" > "$log" 2>&1 || { tail -n 30 "$log" >&2; exit 1; }
        # A script that stops on an error still ends with 0.
        if grep -q "SCRIPT ERROR\|Parse Error" "$log"; then
            grep -m 10 -A 3 "SCRIPT ERROR\|Parse Error" "$log" >&2
            echo "ask.sh: the old game did not answer everything; nothing was written down" >&2
            exit 1
        fi
    done
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
if [[ $size == small ]]; then
    for city in "$asked"/first/city-*.json; do
        name="$(basename "$city")"
        if [[ -f "$of_facts/$name" ]]; then
            if ! cmp -s "$city" "$of_facts/$name"; then
                echo "ask.sh: $name is not the city facts was asked about" >&2
                exit 1
            fi
            mv "$city" "$asked/$name"
        fi
    done
fi
mkdir -p "$folder"
cp "$asked/first"/* "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/large.sha256"
fi
echo "ask.sh: $(ls "$folder" | wc -l) files in $folder"
