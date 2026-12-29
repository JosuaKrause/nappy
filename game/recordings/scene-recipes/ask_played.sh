#!/usr/bin/env bash
# Has the old game play every scene of scene-recipes/ to its end, and writes down what came of it for
# crates/scene-recipes/tests/old_game/played.rs: her place on each tick as the bits of its two numbers, each observation
# with whether it was met, and what the game ends with.
#
#   game/recordings/scene-recipes/ask_played.sh             # the small set, which stands beside the tests
#   game/recordings/scene-recipes/ask_played.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# The small set has her place on every fifteenth tick, the large one on all of them. Every scene is played twice, and
# written down only when both plays are the same. The checksum of the large set goes to played.sha256 beside this script.
# Then the tests are held to it, in game/:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p scene-recipes --features base/old-game-angles --test old_game played
#
# Godot is started without a window, once for each play, at two pictures a tick as tools/scene-recipes.sh starts it; GODOT
# names it, `godot` by default. The project has to have been imported and its sheets baked (tools/check.sh does both).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/scene-recipes/tests/old_game/answers"

usage() { sed -n '2,18s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask_played.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
if [[ $# -gt 1 ]]; then
    usage >&2
    exit 2
fi
if ! "$root/tools/bake-atlases.sh" --check >/dev/null; then
    echo "ask_played.sh: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked." >&2
    exit 1
fi
if [[ $# -eq 0 ]]; then
    size=small
    folder="$small"
else
    size=large
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    if [[ -n "$(ls -A "$folder")" ]]; then
        echo "ask_played.sh: $folder is not empty" >&2
        exit 2
    fi
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-played.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    for recipe in "$root"/scene-recipes/*.json; do
        name="$(basename "$recipe" .json)"
        echo "== $name, the $time time"
        PLAYED_TO="$asked/$time/$name" "${GODOT:-godot}" --headless --path "$root" --fixed-fps 60 \
            res://game/recordings/scene-recipes/played.tscn -- --recipe "$recipe" --recipe-mode scripted \
            --recipe-manifest "$asked/$time/$name.json" --no-save --no-telemetry >"$asked/$time/$name.log" 2>&1
        if [[ ! -s "$asked/$time/$name" ]] || grep -qE 'SCRIPT ERROR|Parse Error' "$asked/$time/$name.log"; then
            tail -20 "$asked/$time/$name.log" >&2
            echo "ask_played.sh: the old game did not play $name; nothing was written down" >&2
            exit 1
        fi
        { echo "== $name"; cat "$asked/$time/$name"; } >> "$asked/$time.lines"
    done
done
if ! diff -q "$asked/first.lines" "$asked/second.lines"; then
    echo "ask_played.sh: the old game played otherwise the second time; nothing was written down" >&2
    exit 1
fi
if [[ $size == small ]]; then
    awk '!/^[0-9]/ || $1 % 15 == 0' "$asked/first.lines" > "$folder/played.lines"
else
    cp "$asked/first.lines" "$folder/played.lines"
    (cd "$folder" && LC_ALL=C sha256sum -- played.lines) > "$here/played.sha256"
fi
echo "ask_played.sh: $(grep -c '^==' "$folder/played.lines") scenes in $folder/played.lines"
