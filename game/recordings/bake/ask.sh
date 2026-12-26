#!/usr/bin/env bash
# Asks the old game for what the bake without Godot makes instead of it, and writes the answers to the fixtures
# of that bake, whose tests hold it to them: the pictures the old game puts together as it starts (the grass with
# its clumps, the curbs in the route's yellow), to the pixel, and the engine's outlines of made pictures.
#
#   game/recordings/bake/ask.sh                       ask again for every fixture
#   game/recordings/bake/ask.sh --many <count> <file> the engine's outlines of <count> made pictures into <file>
#
# Then tools/bake-atlases.sh --test-without-godot. Godot is started without a window, once for each of the two;
# GODOT names it, `godot` by default. The project has to have been imported (tools/check.sh does it); no sheet
# need be baked.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
fixtures="$root/tools/bake-without-godot/tests/fixtures"
folder="$fixtures/composed"
made="$fixtures/made_outlines.txt"

usage() { sed -n '2,11s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

ask() { "${GODOT:-godot}" --headless --path "$root" --script "res://game/recordings/bake/$1" -- "${@:2}" --no-save; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    "")
        [[ $# -eq 0 ]] || { echo "ask.sh: unknown argument" >&2; usage >&2; exit 2; } ;;
    --many)
        if [[ $# -ne 3 || ! "$2" =~ ^[1-9][0-9]*$ || -z "$3" ]]; then
            echo "ask.sh: --many needs a count and a file" >&2
            usage >&2
            exit 2
        fi
        file="$3"
        [[ "$file" == /* ]] || file="$PWD/$file"
        rm -f "$file"
        ask outlines.gd "$file" "$2"
        if [[ ! -s "$file" ]]; then
            echo "ask.sh: the engine did not answer: $3 is not there" >&2
            exit 1
        fi
        echo "ask.sh: $(wc -l <"$file") pictures' outlines in $3"
        exit 0 ;;
    *) echo "ask.sh: unknown argument: $1" >&2; usage >&2; exit 2 ;;
esac

mkdir -p "$folder"
ask ask.gd "$folder"
for picture in grass_0 grass_7 curb_n_on_the_route curb_main_e_on_the_route; do
    if [[ ! -s "$folder/$picture.png" ]]; then
        echo "ask.sh: the old game did not answer to the end: $picture.png is not there" >&2
        exit 1
    fi
done
echo "ask.sh: $(find "$folder" -name '*.png' | wc -l) pictures in $folder"
# The pictures of the lines that are there, answered anew.
ask outlines.gd "$made"
echo "ask.sh: $(wc -l <"$made") pictures' outlines in $made"
