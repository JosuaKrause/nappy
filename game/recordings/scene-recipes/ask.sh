#!/usr/bin/env bash
# Asks the old game what it makes of scene recipes, and writes its answers down for
# crates/scene-recipes/tests/old_game.
#
#   game/recordings/scene-recipes/ask.sh             # the small set, which stands beside the tests
#   game/recordings/scene-recipes/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# Both sets hold what each changed recipe of refusals.cases is refused for, and the city of every recipe of
# scene-recipes/ with what stands in it as its day begins. The small set has a long text as its length and its hash; the large one has it whole, to find what
# differs where a hash does. Everything is asked twice, and written down only when both answers are the same. The
# checksums of the large set go to large.sha256 beside this script. Then the tests are held to it, in game/:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p scene-recipes --test old_game
#
# Godot is started without a window, once for each subject each time; GODOT names it, `godot` by default. The project has
# to have been imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/scene-recipes/tests/old_game/answers"

usage() { sed -n '2,17s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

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

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-scene-recipes.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    for subject in refusals built stood; do
        echo "== $subject, the $time time"
        "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/scene-recipes/ask.gd -- \
            "$subject" "$asked/$time" "$size"
        # A script that stops on an error still ends with 0, so the last file is asked for by name.
        if [[ ! -s "$asked/$time/$subject.done" ]]; then
            echo "ask.sh: the old game did not answer everything; nothing was written down" >&2
            exit 1
        fi
        rm "$asked/$time/$subject.done"
    done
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
echo "ask.sh: $(ls "$folder" | wc -l) files in $folder"
