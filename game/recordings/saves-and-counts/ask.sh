#!/usr/bin/env bash
# Asks the old game what it writes into a save and reads back out of one, and which names its page counter sends, and
# writes the answers down for the tests of the crate `saves-and-counts`.
#
#   game/recordings/saves-and-counts/ask.sh             # the small set, which stands beside the tests
#   game/recordings/saves-and-counts/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# Everything is asked twice, and written down only when both answers are the same. The checksums of the large set go to
# large.sha256 beside this script, so what changed shows in the diff. Then the tests are held to it, in game/, with the
# angles of the machine that answered:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p saves-and-counts old_game
#
# Godot is started without a window, once for each time; GODOT names it, `godot` by default. The project has to have
# been imported and its sheets baked (tools/check.sh does both). The old game reads its saves here out of a folder of
# this run's own, never out of user://, and writes none.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

usage() { sed -n '2,16s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
if [[ $# -gt 1 ]]; then
    usage >&2
    exit 2
fi
if [[ ! -d "$root/.godot/imported" ]] || ! "$root/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
    echo "ask.sh: this checkout is not imported and baked; run tools/check.sh first" >&2
    exit 2
fi
if [[ $# -eq 0 ]]; then
    size=small
    folder="$root/game/crates/saves-and-counts/src/old_game"
else
    size=large
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    if [[ -n "$(ls -A "$folder")" ]]; then
        echo "ask.sh: $folder is not empty" >&2
        exit 2
    fi
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-saves.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    log="$asked/log-$time"
    code=0
    # A script of the asking's own that breaks leaves the engine standing with nobody to end it, so this run is ended as
    # soon as one does. The old game's errors on a broken save are answers: it reports them and goes on.
    timeout -k 5 900 "${GODOT:-godot}" --headless --path "$root" res://game/recordings/saves-and-counts/ask.tscn \
        -- "$asked/$time" "$size" >"$log" 2>&1 &
    game=$!
    while kill -0 "$game" 2>/dev/null; do
        if grep -qE 'Parse Error|^ +at: .*\(res://game/recordings/' "$log" 2>/dev/null; then
            sleep 1
            kill "$game" 2>/dev/null || true
        fi
        sleep 0.5
    done
    wait "$game" || code=$?
    # A save that is no save makes the old game say so on the console; a script that breaks is another matter.
    if [[ $code -ne 0 ]] || [[ ! -s "$asked/$time/counts.answers" ]]; then
        tail -40 "$log" >&2
        exit 1
    fi
    grep -E '^ask:' "$log"
    { grep -E '^(SCRIPT )?ERROR' "$log" || true; } | sort | uniq -c | head -20
done
if ! diff -q "$asked/first/saves.answers" "$asked/second/saves.answers" \
    || ! diff -q "$asked/first/counts.answers" "$asked/second/counts.answers"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$folder"
cp "$asked/first"/*.answers "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *.answers) > "$here/large.sha256"
fi
echo "ask.sh: written into $folder"
