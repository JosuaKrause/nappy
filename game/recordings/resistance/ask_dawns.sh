#!/usr/bin/env bash
# Asks the old game what the resistance's dawns offer in three cities, and writes its answers down for the module
# tasks/old_game of crates/resistance.
#
#   game/recordings/resistance/ask_dawns.sh             # the small set, which stands beside the tests
#   game/recordings/resistance/ask_dawns.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# The small set holds a few dawns of the city 4242 and of the city 17, whose streets are uneven; the large set holds
# fourteen days of the cities 4242, 90 and 17, each in five runs that do, lose or leave the tasks of the days before
# (dawns.gd says which). Each dawn is what the run held, what the old director asked of the siting and the walk and was
# answered, and what it offered. Everything is asked twice, and written down only when both answers are the same. The
# checksums of the large set go to dawns-large.sha256 beside this script. Then the tests are held to it, in game/:
#
#   OLD_GAME_DAWNS=FOLDER cargo test --release -p resistance --lib tasks::old_game
#
# Godot is started without a window, once each time; GODOT names it, `godot` by default. The project has to have been
# imported and its sheets baked (tools/check.sh does both): ask_dawns.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/resistance/tests/old_game/dawns"

usage() { sed -n '2,18s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask_dawns.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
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
        echo "ask_dawns.sh: $folder is not empty" >&2
        exit 2
    fi
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-dawns.XXXXXX")"
trap '[[ -n "$asked" && -d "$asked" ]] && rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/resistance/ask_dawns.gd -- "$asked/$time" "$size" --no-save
    # A script that stops on an error still ends with 0, so the last file is asked for by name.
    if [[ ! -s "$asked/$time/done" ]]; then
        echo "ask_dawns.sh: the old game did not answer everything; nothing was written down" >&2
        exit 1
    fi
    rm "$asked/$time/done"
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask_dawns.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$folder"
if [[ $size == small ]]; then
    # The cities of the small set stand beside the happenings' answers, which ask.sh writes: they are not kept twice.
    for city in "$asked/first"/city-*.json; do
        if ! cmp -s "$city" "$root/game/crates/resistance/tests/old_game/answers/$(basename "$city")"; then
            echo "ask_dawns.sh: $(basename "$city") is not the city beside the other answers; run ask.sh" >&2
            exit 1
        fi
    done
    cp "$asked/first"/dawns* "$folder/"
else
    cp "$asked/first"/* "$folder/"
fi
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/dawns-large.sha256"
fi
echo "ask_dawns.sh: $(ls "$folder" | wc -l) files in $folder"
