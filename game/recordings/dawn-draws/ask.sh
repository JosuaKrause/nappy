#!/usr/bin/env bash
# Asks the old game what the draws of a day's units ask and are answered, in whole dawns and on walks, and writes it down for
# crates/dawn-draws/tests/old_game: the bags with every marble that came up, the ground of the rows, each plan built and
# judged, and what a walk's draws ahead of their turn came to.
#
#   game/recordings/dawn-draws/ask.sh             # the small set, which stands beside the tests
#   game/recordings/dawn-draws/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# The dawns are the dawn recorder's (game/recordings/dawn): their city, places and draws are read from its files. The large
# set is twelve of them and three walks, the small one the first units of two and a walk; ask.gd names the days. Everything
# is asked twice, and written down only when both answers are the same. The checksums of the large set go to large.sha256
# beside this script. Then the tests are held to it, in game/, DAWN_ANSWERS naming the recorder's large set:
#
#   DAWN_ANSWERS=DAWNS OLD_GAME_ANSWERS=FOLDER cargo test --release -p dawn-draws --test old_game
#
# Godot is started without a window, once each time; GODOT names it, `godot` by default. The project has to have been
# imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/dawn-draws/tests/old_game/answers"

usage() { sed -n '2,20s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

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

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-dawn-draws.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/dawn-draws/ask.gd -- "$asked/$time" "$size" --no-save \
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
