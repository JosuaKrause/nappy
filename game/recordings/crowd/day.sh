#!/usr/bin/env bash
# Asks the old game everything the keeper of the new game's crowd is held to, and writes its answers down for
# crates/crowd/tests/old_game.
#
#   game/recordings/crowd/day.sh             # the small set, which stands beside the tests
#   game/recordings/crowd/day.sh FOLDER      # every body of every snapshot, into FOLDER, which has to be empty or not there
#
# Everything is asked twice, and written down only when both answers are the same. The checksums of the large set go to
# day_large.sha256 beside this script. Then the tests are held to it, in game/, with the angles of the machine that
# answered:
#
#   OLD_GAME_DAYS=FOLDER cargo test --release -p crowd --features base/old-game-angles --test old_game
#
# Godot is started without a window, once for each time; GODOT names it, `godot` by default. The project has to have
# been imported and its sheets baked (tools/check.sh does both): day_ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/crowd/tests/old_game/answers"

# Each is a script beside this one that says what it asks.
subjects=(day her)

usage() { sed -n '2,16s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "day.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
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
        echo "day.sh: $folder is not empty" >&2
        exit 2
    fi
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-days.XXXXXX")"
for time in first second; do
    mkdir "$asked/$time"
    for subject in "${subjects[@]}"; do
        echo "== $subject, the $time time"
        "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/crowd/day_ask.gd -- \
            "$subject" "$asked/$time" "$size" --no-save 2>&1 | tee "$asked/told"
        # An error of a script leaves its function where it stands and the day goes on, so it is no answer.
        if grep -q 'SCRIPT ERROR' "$asked/told"; then
            echo "day.sh: a script stopped on an error; nothing is to be used" >&2
            exit 1
        fi
    done
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "day.sh: the old game answered otherwise the second time; nothing was written down (both are in $asked)" >&2
    exit 1
fi
mkdir -p "$folder"
cp "$asked/first"/* "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/day_large.sha256"
fi
# Kept where the two answers differ, to be looked at; gone once they are written down.
case "$asked" in
    */ask-days.??????) rm -rf -- "$asked" ;;
esac
echo "day.sh: $(ls "$folder" | wc -l) files in $folder"
