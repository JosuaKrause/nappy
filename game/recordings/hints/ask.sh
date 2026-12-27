#!/usr/bin/env bash
# Asks the old game what its hints say, step by step, over the walks of walks.tsv, for the crate `hints`.
#
#   game/recordings/hints/ask.sh             # the small set, which stands beside the tests
#   game/recordings/hints/ask.sh FOLDER      # every walk, into FOLDER, which has to be empty or not there
#
# A walk writes an event and an answer of its noise when it first comes and when it changes, so both stand until then.
# Each walk is played twice and written only when both plays are the same. The small set is the walks named in
# `small` below. The checksums of the large set go to large.sha256 beside this script. Then the test is held to it:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p hints --features base/old-game-angles old_game
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to be imported and its
# sheets baked (tools/check.sh does both). No save and no log of the game is written.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="accident"

usage() { sed -n '2,14s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
[[ $# -le 1 ]] || { usage >&2; exit 2; }
if [[ ! -d "$root/.godot/imported" ]] || ! "$root/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
    echo "ask.sh: this checkout is not imported and baked; run tools/check.sh first" >&2
    exit 2
fi
if [[ $# -eq 0 ]]; then
    folder="$root/game/crates/hints/tests/old_game/answers"
    mkdir -p "$folder"
    only="$small"
else
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    [[ -z "$(ls -A "$folder")" ]] || { echo "ask.sh: $folder is not empty" >&2; exit 2; }
    only=""
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-hints.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
mkdir "$asked/first" "$asked/second"

# One play of a walk: the file, then the steps, then the tiles she is steered to (empty for a walk the dev flags
# walk), then what is done to the run on the way (empty for most), then the dev flags.
play() {
    local file="$1" steps="$2" via="$3" acts="$4" code=0
    shift 4
    HINTS_OUT="$file" HINTS_LAST="$steps" HINTS_VIA="$via" HINTS_ACTS="$acts" timeout 900 "${GODOT:-godot}" --headless --path "$root" --fixed-fps 30 \
        --log-file "$file.godot.log" res://game/recordings/hints/record.tscn -- --no-save --no-telemetry "$@" \
        >"$file.log" 2>&1 || code=$?
    if [[ $code -ne 0 || ! -s "$file" ]] || grep -qE 'SCRIPT ERROR|Parse Error' "$file.log"; then
        echo "ask.sh: the walk was not written (exit $code):" >&2
        grep -E -A4 'ERROR|Error' "$file.log" | head -30 >&2
        return 1
    fi
}

while IFS=$'\t' read -r name steps how via acts; do
    [[ "$name" == "#"* || -z "$name" ]] && continue
    [[ -z "$only" || " $only " == *" $name "* ]] || continue
    read -ra flags <<<"$how"
    [[ "$via" == "-" ]] && via=""
    echo "== $name"
    play "$asked/first/$name.walk" "$steps" "$via" "$acts" "${flags[@]}" </dev/null
    play "$asked/second/$name.walk" "$steps" "$via" "$acts" "${flags[@]}" </dev/null
    if ! cmp "$asked/first/$name.walk" "$asked/second/$name.walk"; then
        echo "ask.sh: the old game walked $name otherwise the second time; nothing was written down" >&2
        exit 1
    fi
    cp "$asked/first/$name.walk" "$folder/$name.walk"
    cp "$asked/first"/city-*.json "$folder/"
done <"$here/walks.tsv"
if [[ $# -eq 1 ]]; then
    (cd "$folder" && sha256sum ./* | sed 's#\./##') >"$here/large.sha256"
fi
echo "ask.sh: $(du -sh "$folder" | cut -f1) in the set"
