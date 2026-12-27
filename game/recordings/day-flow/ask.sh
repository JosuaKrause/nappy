#!/usr/bin/env bash
# Asks the old game what its opening shot, its beat on a loss and its morning fade do, and writes its answers down for
# crates/day-flow/tests/old_game.
#
#   game/recordings/day-flow/ask.sh             # the small set, which stands beside the tests
#   game/recordings/day-flow/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# Everything is asked twice, and written down only when both answers are the same. The checksum of the large set goes to
# large.sha256 beside this script. Then the tests are held to it, in game/, with the angles of the machine that answered:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p day-flow --features base/old-game-angles --test old_game
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to have been imported and its
# sheets baked (tools/check.sh does both).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

usage() { sed -n '2,15s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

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
    folder="$root/game/crates/day-flow/tests/old_game/answers"
else
    size=large
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    if [[ -n "$(ls -A "$folder")" ]]; then
        echo "ask.sh: $folder is not empty" >&2
        exit 2
    fi
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-day-flow.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    timeout -k 5 600 "${GODOT:-godot}" --headless --path "$root" res://game/recordings/day-flow/ask.tscn -- \
        "$asked/$time" "$size" >"$asked/$time.log" 2>&1 || { cat "$asked/$time.log" >&2; exit 1; }
    if grep -E 'SCRIPT ERROR|Parse Error' "$asked/$time.log" >&2; then exit 1; fi
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$folder"
cp "$asked/first"/* "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/large.sha256"
fi
echo "ask.sh: $(wc -l < "$folder/day-flow.answers") lines in $folder"
