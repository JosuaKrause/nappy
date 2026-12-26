#!/usr/bin/env bash
# Asks the old game for the ground it lays, piece by piece, and writes its answers down for
# crates/atlas-and-ground/src/ground/tests/old_game.rs.
#
#   game/recordings/atlas-and-ground/ask.sh             # the small set, which stands beside the tests
#   game/recordings/atlas-and-ground/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# Everything is asked twice, and written down only when both answers are the same. The checksums of the large set go to
# large.sha256 beside this script, so what changed shows in the diff. Then the tests are held to it, in game/:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p atlas-and-ground old_game
#
# The city is the one `facts` recorded (crates/facts/tests/old_game/answers/), and the script refuses a city that
# came out otherwise; the large set also makes cities of other seeds and sizes, whose files it writes. Godot is
# started without a window, once for each time; GODOT names it, `godot` by default. The project has to have been
# imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/atlas-and-ground/tests/old_game/answers"

usage() { sed -n '2,16s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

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

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-ground.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the ground, the $time time"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/atlas-and-ground/ask.gd -- \
        "$asked/$time" "$size" --no-save
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
if [[ -z "$(ls -A "$asked/first")" ]]; then
    echo "ask.sh: the old game wrote nothing" >&2
    exit 1
fi
if [[ $size == small ]]; then
    rm -f "$small"/*.bin
fi
mkdir -p "$folder"
cp "$asked/first"/* "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/large.sha256"
fi
echo "ask.sh: $(ls "$folder" | wc -l) files in $folder"
