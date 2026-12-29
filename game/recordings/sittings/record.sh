#!/usr/bin/env bash
# Has the old game be played from its title on, by what sittings.tsv says is pressed, and writes down each picture.
#
# usage:
#   game/recordings/sittings/record.sh small [FOLDER]     # every line of sittings.tsv, packed, in place of those checked in
#   game/recordings/sittings/record.sh one NAME FILE      # one of them, as text, to look at
#   game/recordings/sittings/record.sh moments NAME FILE  # the same played once, with ../moments/count.gd looking on: FILE.met.tsv
#
# A line with a run in its last column is played with a save, as a player's page is: that run is there before the page is
# opened. What is written, deleted and counted then is kept too, as NAME.kept.gz or FILE.kept.
#
# Each is played twice and written only where both came out the same. Another machine's sines may end on another digit.
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to be imported and its sheets
# baked: tools/check.sh does both. No log of the game is written, and a save only in a folder of this run's own.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

usage() { sed -n '2,15s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }
refuse() { echo "record.sh: $1" >&2; usage >&2; exit 2; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    small) [[ $# -le 2 && "${2:-}" != -* ]] || refuse "small takes a folder at the most" ;;
    one|moments) [[ $# -eq 3 && "$2" != -* && "$3" != -* ]] || refuse "$1 takes a name and a file" ;;
    "") refuse "nothing asked" ;;
    *) refuse "unknown word: $1" ;;
esac
if [[ ! -d "$root/.godot/imported" ]] || ! "$root/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
    echo "record.sh: this checkout is not imported and baked; run tools/check.sh first" >&2
    exit 2
fi

moments=""
[[ "$1" != moments ]] || moments="$(cd "$(dirname "$3")" && pwd)/$(basename "$3")"
work="$(mktemp -d "${TMPDIR:-/tmp}/record-sittings.XXXXXX")"
trap 'rm -rf "$work"' EXIT

# Plays a line of the table into $1.
play() {
    local file="$1" pictures="$2" flags="$3" input="$4" run="$5" code=0 keeps=""
    if [[ "$run" != "-" ]]; then
        keeps="$file.keeps"
        mkdir "$keeps"
    fi
    # shellcheck disable=SC2086 # the flags are words of their own
    SITTING_OUT="$file" SITTING_PICTURES="$pictures" SITTING_INPUT="$input" SITTING_KEEPS="$keeps" SITTING_RUN="$run" SITTING_MOMENTS="$moments" \
        timeout 1800 "${GODOT:-godot}" --headless --path "$root" --fixed-fps 30 --resolution 1280x720 \
        --log-file "$file.godot.log" res://game/recordings/sittings/record.tscn -- --no-save --no-telemetry $flags \
        >"$file.log" 2>&1 &
    local game=$!
    # A script that breaks leaves the engine standing with nobody to end it, so this run is ended as soon as one does.
    while kill -0 "$game" 2>/dev/null; do
        if grep -qE 'SCRIPT ERROR|Parse Error' "$file.log" 2>/dev/null; then
            sleep 1
            kill "$game" 2>/dev/null || true
        fi
        sleep 0.5
    done
    wait "$game" || code=$?
    if [[ $code -ne 0 ]] || grep -qE 'SCRIPT ERROR|Parse Error' "$file.log" || [[ ! -s "$file" ]]; then
        echo "record.sh: not written (exit $code):" >&2
        grep -E 'ERROR|Error' "$file.log" | head -20 >&2
        return 1
    fi
    grep '^sittings:' "$file.log"
}

record() {
    local file="$1"
    local played="$work/played-$found" part
    mkdir "$played"
    play "$played/first" "$2" "$3" "$4" "$5"
    [[ -n "$moments" ]] || play "$played/second" "$2" "$3" "$4" "$5" >/dev/null
    for part in "" ${keeps_too:+.keeps/kept}; do
        [[ -n "$moments" ]] || cmp "$played/first$part" "$played/second$part" || { echo "record.sh: the second time it went otherwise" >&2; return 1; }
    done
    cp "$played/first" "$file"
    [[ -z "$keeps_too" ]] || cp "$played/first.keeps/kept" "$file.kept"
}

found=0
while IFS=$'\t' read -r name pictures flags input run; do
    [[ "$name" == "#"* || "$name" == sitting ]] && continue
    keeps_too=""
    [[ "$run" == "-" ]] || keeps_too=yes
    if [[ "$1" == small ]]; then
        folder="${2:-$here/small}"
        mkdir -p "$folder"
        record "$work/$name" "$pictures" "$flags" "$input" "$run" </dev/null
        gzip -9 -n -c "$work/$name" >"$folder/$name.gz"
        [[ -z "$keeps_too" ]] || gzip -9 -n -c "$work/$name.kept" >"$folder/$name.kept.gz"
        found=$((found + 1))
    elif [[ "$name" == "$2" ]]; then
        record "$3" "$pictures" "$flags" "$input" "$run" </dev/null
        found=$((found + 1))
    fi
done <"$here/sittings.tsv"
[[ "$found" -gt 0 ]] || refuse "no sitting is named ${2:-}"
