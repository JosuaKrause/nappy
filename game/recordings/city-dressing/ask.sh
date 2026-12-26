#!/usr/bin/env bash
# Asks the old game what the crate `city-dressing` is held to, and writes its answers down for its tests.
#
#   game/recordings/city-dressing/ask.sh          # the small set, into game/crates/city-dressing/tests/old_game/
#   game/recordings/city-dressing/ask.sh FOLDER   # the large one, into FOLDER, which has to be empty or not there
#
# Everything is asked twice, and written down only when both answers are the same. The checksums of the large set go to
# large.sha256 beside this script, so what changed shows in the diff. Then the tests are held to it, in game/; those of
# the large set are left out, and say so, unless they are asked for:
#
#   cargo test --release -p city-dressing
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p city-dressing -- --ignored
#
# Godot is started without a window, once each time; GODOT names it, `godot` by default. The project has to have been
# imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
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
if [[ $# -eq 0 ]]; then
    size=small
    folder="$root/game/crates/city-dressing/tests/old_game"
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

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-dressing.XXXXXX")"
trap 'rm -rf "${asked:?}"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    log="$asked/$time.log"
    if ! "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/city-dressing/ask.gd -- \
            "$size" "$asked/$time" --no-save >"$log" 2>&1 || grep -qE '^(SCRIPT )?ERROR' "$log"; then
        grep -E -A4 'ERROR|ask\.gd' "$log" | head -40 >&2
        echo "ask.sh: the asking failed" >&2
        exit 1
    fi
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
if [[ $size == small ]]; then
    rm -f "${folder:?}"/*.txt
fi
cp "$asked/first"/* "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/large.sha256"
fi
echo "ask.sh: $(ls "$folder" | wc -l) files, $(du -sh "$folder" | cut -f1) in $folder"
