#!/usr/bin/env bash
# Asks the old game which picture an event shows, how large it is and which ground it covers, and writes its answers
# down for crates/picture-tables/tests/old_game.
#
#   game/recordings/picture-tables/ask.sh             # the small set, which stands beside the tests
#   game/recordings/picture-tables/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# Both sets hold every table whole: each row's look, each look's modelled figures and its picture in a thought, the
# layers of every partly animated picture, the pose of a man under every set of answers his event can give, and whether
# each picture of the events' and the buildings' sheets is held whole. The small set asks a placement's boxes on the city
# 4242 at one tile of each kind of ground; the large one on the cities 4242, 4245 and 4247 at twelve of each. Everything
# is asked twice, and written down only when both answers are the same. The checksums of the large set go to
# large.sha256 beside this script. Then the tests are held to it, in game/:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p picture-tables --test old_game
#
# Godot is started without a window, once each time; GODOT names it, `godot` by default. The project has to have been
# imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise. It removes nothing: what it
# asked stays in the folder of its own that it names at the end.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/picture-tables/tests/old_game/answers"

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

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-picture-tables.XXXXXX")"
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/picture-tables/ask.gd -- \
        "$asked/$time" "$size" --no-save
    # A script that stops on an error still ends with 0, so the last file is asked for by name.
    if [[ ! -s "$asked/$time/done" ]]; then
        echo "ask.sh: the old game did not answer everything; nothing was written down" >&2
        exit 1
    fi
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$folder"
cp "$asked/first"/*.answers "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/large.sha256"
fi
echo "ask.sh: $(ls "$folder" | wc -l) files in $folder; asked in $asked"
