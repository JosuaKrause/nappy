#!/usr/bin/env bash
# Has the old route rig walk the walks of walks.tsv and writes down what it was lent and what it did, and what the old game
# presses for words of `--walk` (words.gd, into words.answers), for the crate `rigs`.
#
#   game/recordings/rigs/ask.sh               # the small set, which stands beside the tests
#   game/recordings/rigs/ask.sh FOLDER        # the large set, into FOLDER, which has to be empty or not there
#   game/recordings/rigs/ask.sh one NAME FILE # one walk of either set, played once, to look at
#   game/recordings/rigs/ask.sh words         # the words alone, beside the tests
#
# book.gd says what a walk's lines are. Each walk is played twice and written only where both plays are the same. The
# checksums of the large set go to large.sha256 beside this script. Then the test is held to it, in game/:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p rigs --features base/old-game-angles old_game
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to be imported and its sheets
# baked (tools/check.sh does both). No save and no log of the game is written.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

usage() { sed -n '2,16s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }
refuse() { echo "ask.sh: $1" >&2; usage >&2; exit 2; }

only="" set_name=small folder="$root/game/crates/rigs/tests/old_game/answers"
case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) refuse "unknown flag: $1" ;;
    one)
        [[ $# -eq 3 ]] || refuse "one takes a walk's name and a file"
        only="$2" ;;
    words) only=words ;;
    "") ;;
    *)
        [[ $# -eq 1 ]] || refuse "one folder at most"
        set_name=large
        mkdir -p "$1"
        folder="$(cd "$1" && pwd)"
        [[ -z "$(ls -A "$folder")" ]] || { echo "ask.sh: $folder is not empty" >&2; exit 2; } ;;
esac
if [[ ! -d "$root/.godot/imported" ]] || ! "$root/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
    echo "ask.sh: this checkout is not imported and baked; run tools/check.sh first" >&2
    exit 2
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-rigs.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
mkdir "$asked/first" "$asked/second"

# One play of a walk: the file, after how many steps it ends, how often the planner is asked, and the dev flags; with none it is
# the words that are asked.
play() {
    local file="$1" steps="$2" asks="$3" code=0 scene=record
    shift 3
    [[ $# -gt 0 ]] || scene=words
    RIGS_OUT="$file" RIGS_LAST="$steps" RIGS_ASKS="$asks" timeout 1800 "${GODOT:-godot}" --headless --path "$root" \
        --fixed-fps 30 --log-file "$file.godot.log" res://game/recordings/rigs/$scene.tscn -- --no-save --no-telemetry "$@" \
        >"$file.log" 2>&1 || code=$?
    if [[ $code -ne 0 || ! -s "$file" ]] || grep -qE 'SCRIPT ERROR|Parse Error|rigs: \[' "$file.log"; then
        echo "ask.sh: the walk was not written (exit $code):" >&2
        grep -E -A4 'ERROR|Error' "$file.log" | head -30 >&2
        return 1
    fi
}

if [[ -z "$only" || "$only" == words ]]; then
    echo "== words"
    for time in first second; do play "$asked/$time/words.answers" 0 0; done
    cmp "$asked/first/words.answers" "$asked/second/words.answers"
    mkdir -p "$folder"
    cp "$asked/first/words.answers" "$folder/"
    [[ -z "$only" ]] || exit 0
fi

found=0
while IFS=$'\t' read -r of name steps asks how; do
    [[ "$of" == "#"* || -z "$of" ]] && continue
    if [[ -n "$only" ]]; then
        [[ "$name" == "$only" && $found -eq 0 ]] || continue
    elif [[ "$of" != "$set_name" ]]; then
        continue
    fi
    found=1
    read -ra flags <<<"$how"
    echo "== $name"
    play "$asked/first/$name.walk" "$steps" "$asks" "${flags[@]}" </dev/null
    if [[ -n "$only" ]]; then
        cp "$asked/first/$name.walk" "$3"
        cp "$asked/first"/city-*.json "$(dirname "$3")/"
        continue
    fi
    play "$asked/second/$name.walk" "$steps" "$asks" "${flags[@]}" </dev/null
    if ! cmp "$asked/first/$name.walk" "$asked/second/$name.walk"; then
        echo "ask.sh: the old game walked $name otherwise the second time; nothing was written down" >&2
        exit 1
    fi
    mkdir -p "$folder"
    cp "$asked/first/$name.walk" "$folder/$name.walk"
    # The small set's city stands beside the tests of `facts` already.
    [[ $set_name == small ]] || cp "$asked/first"/city-*.json "$folder/"
done <"$here/walks.tsv"
[[ $found -eq 1 ]] || refuse "no such walk: $only"
if [[ $set_name == large && -z "$only" ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) >"$here/large.sha256"
fi
[[ -n "$only" ]] || echo "ask.sh: $(du -sh "$folder" | cut -f1) in the set"
