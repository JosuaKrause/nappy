#!/usr/bin/env bash
# Asks the old game what the crates `houses` and `shadows` are held to, and writes its answers down for their tests.
#
#   game/recordings/houses/ask.sh             # the small set, which stands beside the tests
#   game/recordings/houses/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# The two sets ask the same. The small one has of each house a count and a hash of its pieces, the large one the pieces
# themselves, one a line, which say what differs. The authored scenes are asked too: one in the small set, and in the large
# one every scene that shows a part of its city or furnishes a roof. The walls that can fall are asked of the same cities,
# and in the large set of two more and of the facts' 24. Everything is asked twice, and written down only when
# both answers are the same. The checksums of the large set go to large.sha256 beside this script. The tests are held to it, in game/, with
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p houses -p shadows old_game
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to have been imported and its
# sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise. What was asked stays in a folder of its own
# under TMPDIR, which the last line names.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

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
    folder="$root/game/crates/houses/tests/old_game/answers"
    mkdir -p "$folder"
else
    size=large
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    if [[ -n "$(ls -A "$folder")" ]]; then
        echo "ask.sh: $folder is not empty" >&2
        exit 2
    fi
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-houses.XXXXXX")"
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/houses/ask.gd -- \
        "$asked/$time" "$size" --no-save
    if [[ ! -e "$asked/$time/outlines.txt" ]]; then
        echo "ask.sh: the old game did not answer to the end; nothing was written down" >&2
        exit 1
    fi
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
cp "$asked/first"/* "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/large.sha256"
fi
echo "ask.sh: $(ls "$folder" | wc -l) files in $folder, asked in $asked"
