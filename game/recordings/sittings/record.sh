#!/usr/bin/env bash
# Has the old game be played from its title on, by what sittings.tsv says is pressed, and writes down each picture.
#
# usage:
#   game/recordings/sittings/record.sh small [FOLDER]     # every line of sittings.tsv, packed, in place of those checked in
#   game/recordings/sittings/record.sh one NAME FILE      # one of them, as text, to look at
#
# Each is played twice and written only where both came out the same. Another machine's sines may end on another digit.
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to be imported and its sheets
# baked: tools/check.sh does both. No save and no log of the game is written.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

usage() { sed -n '2,11s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }
refuse() { echo "record.sh: $1" >&2; usage >&2; exit 2; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    small) [[ $# -le 2 && "${2:-}" != -* ]] || refuse "small takes a folder at the most" ;;
    one) [[ $# -eq 3 && "$2" != -* && "$3" != -* ]] || refuse "one takes a name and a file" ;;
    "") refuse "nothing asked" ;;
    *) refuse "unknown word: $1" ;;
esac
if [[ ! -d "$root/.godot/imported" ]] || ! "$root/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
    echo "record.sh: this checkout is not imported and baked; run tools/check.sh first" >&2
    exit 2
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/record-sittings.XXXXXX")"
trap 'rm -rf "$work"' EXIT

# Plays a line of the table into $1.
play() {
    local file="$1" pictures="$2" flags="$3" input="$4" code=0
    # shellcheck disable=SC2086 # the flags are words of their own
    SITTING_OUT="$file" SITTING_PICTURES="$pictures" SITTING_INPUT="$input" \
        timeout 1800 "${GODOT:-godot}" --headless --path "$root" --fixed-fps 30 --resolution 1280x720 \
        --log-file "$file.godot.log" res://game/recordings/sittings/record.tscn -- --no-save --no-telemetry $flags \
        >"$file.log" 2>&1 || code=$?
    if [[ $code -ne 0 ]] || grep -qE 'SCRIPT ERROR|Parse Error' "$file.log" || [[ ! -s "$file" ]]; then
        echo "record.sh: not written (exit $code):" >&2
        grep -E 'ERROR|Error' "$file.log" | head -20 >&2
        return 1
    fi
    grep '^sittings:' "$file.log"
}

record() {
    local file="$1"
    play "$work/first" "$2" "$3" "$4"
    play "$work/second" "$2" "$3" "$4" >/dev/null
    cmp "$work/first" "$work/second" || { echo "record.sh: the second time it went otherwise" >&2; return 1; }
    cp "$work/first" "$file"
}

found=0
while IFS=$'\t' read -r name pictures flags input; do
    [[ "$name" == "#"* || "$name" == sitting ]] && continue
    if [[ "$1" == small ]]; then
        folder="${2:-$here/small}"
        mkdir -p "$folder"
        record "$work/$name" "$pictures" "$flags" "$input" </dev/null
        gzip -9 -n -c "$work/$name" >"$folder/$name.gz"
        found=1
    elif [[ "$name" == "$2" ]]; then
        record "$3" "$pictures" "$flags" "$input" </dev/null
        found=1
    fi
done <"$here/sittings.tsv"
[[ "$found" == 1 ]] || refuse "no sitting is named ${2:-}"
