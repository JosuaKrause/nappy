#!/usr/bin/env bash
# Asks the old game what its looks of events draw, and writes the answers down for the crate `event-looks`.
#
#   game/recordings/event-looks/ask.sh             # the small set, which stands beside the tests
#   game/recordings/event-looks/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# Everything is asked twice, and written down only when both answers are the same. The checksums of the large set go to
# large.sha256 beside this script, so what changed shows in the diff. Then the tests are held to it, in game/, with the
# angles of the machine that answered:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p event-looks --features base/old-game-angles old_game
#
# Godot is started without a window, once for each subject and time; GODOT names it, `godot` by default. The project has
# to have been imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/event-looks/tests/old_game/answers"

# Each is a script beside this one that says what it asks.
subjects=(people vehicles)

usage() { sed -n '2,13s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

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

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-event-looks.XXXXXX")"
for time in first second; do
    mkdir "$asked/$time"
    for subject in "${subjects[@]}"; do
        echo "== $subject, the $time time"
        "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/event-looks/ask.gd -- \
            --no-save "$subject" "$asked/$time" "$size" 2>&1 | tee "$asked/$time.log"
        # A script that fails ends its own function and Godot leaves with 0, so what it prints is read.
        if grep -q 'SCRIPT ERROR\|^ERROR' "$asked/$time.log"; then
            echo "ask.sh: the old game reported an error for $subject; nothing was written down (see $asked)" >&2
            exit 1
        fi
    done
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down (see $asked)" >&2
    exit 1
fi
mkdir -p "$folder"
cp "$asked/first"/* "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/large.sha256"
fi
echo "ask.sh: $(ls "$folder" | wc -l) files in $folder"
