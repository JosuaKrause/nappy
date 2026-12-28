#!/usr/bin/env bash
# Has the old game play the run log's cases and write down what its observer reads in each step and every line of the log.
#
# usage: game/recordings/the-run-log/ask.sh [--once] [--large] [FOLDER]
#
# The answers go to FOLDER, by default the set checked in beside the tests of the crate `the-run-log`; with --large the
# longer set, to a folder of yours, whose sums are large.sha256 here. Each case is played
# twice and written only where both runs agree; with --once it is played once. The date, the time and the build in the
# log's first line are put to fixed words, so that the set can be asked again to the byte. The checkout has to be imported
# and its sheets baked (tools/check.sh). Godot is started without a window; GODOT names it, `godot` by default.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
usage() { sed -n '2,10s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

times=2 set=small folder="$root/game/crates/the-run-log/tests/old_game/answers"
for word in "$@"; do
    case "$word" in
        --help|-h) usage; exit 0 ;;
        --once) times=1 ;;
        --large) set=large ;;
        -*) echo "ask.sh: unknown flag: $word" >&2; usage >&2; exit 2 ;;
        *) folder="$word" ;;
    esac
done
if [[ ! -d "$root/.godot/imported" ]] || ! "$root/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
    echo "ask.sh: this checkout is not imported and baked; run tools/check.sh first" >&2
    exit 2
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/ask-run-log.XXXXXX")"
trap '[[ -n "${work:-}" && -d "$work" ]] && rm -r "$work"' EXIT
mkdir -p "$folder"

# play FILE CASE DEV FLAGS...
play() {
    local file="$1" name="$2" code=0
    shift 2
    LOG_OUT="$file" LOG_CASE="$name" timeout 1800 "${GODOT:-godot}" --headless --path "$root" --fixed-fps 30 \
        --log-file "$file.godot.log" res://game/recordings/the-run-log/record.tscn -- --no-save "$@" >"$file.log" 2>&1 &
    local game=$!
    # A script that breaks leaves the game standing, with nobody to end it.
    while kill -0 "$game" 2>/dev/null; do
        if grep -q 'SCRIPT ERROR' "$file.log" 2>/dev/null; then kill "$game" 2>/dev/null || true; fi
        sleep 1
    done
    wait "$game" || code=$?
    if [[ $code -ne 0 || ! -s "$file" ]] || grep -qE 'SCRIPT ERROR|Parse Error' "$file.log"; then
        echo "ask.sh: the case $name was not written (exit $code):" >&2
        grep -E 'ERROR|Error|log:' "$file.log" | head -20 >&2
        return 1
    fi
    sed -i -E 's/^L nappy (run|rig) log  [^ ]+  version .*$/L nappy \1 log  STAMP  version VERSION/' "$file"
}

cases() {
    if [[ "$set" == small ]]; then
        printf '%s\n' 'days --seed 4242' 'walk-5 --seed 4245 --day 5' 'stand --seed 4242' 'strike --seed 4245'
    else
        printf '%s\n' 'long-1 --seed 4245 --day 1' 'long-5 --seed 4245 --day 5' 'long-9 --seed 4242 --day 9' \
            'long-14 --seed 4242 --day 14'
    fi
}

while read -r name flags; do
    read -ra words <<<"$flags"
    play "$work/$name" "$name" "${words[@]}" </dev/null
    if [[ $times -eq 2 ]]; then
        play "$work/$name.again" "$name" "${words[@]}" </dev/null
        cmp "$work/$name" "$work/$name.again" \
            || { echo "ask.sh: the old game played $name otherwise the second time:" >&2
                 diff "$work/$name" "$work/$name.again" | head -8 | cut -c1-200 >&2; exit 1; }
    fi
    cp "$work/$name" "$folder/$name.answers"
    echo "ask.sh: $name, $(grep -c '^S ' "$work/$name") steps, $(wc -c <"$work/$name") bytes"
done < <(cases)
