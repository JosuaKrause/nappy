#!/usr/bin/env bash
# Asks the old game for the pictures it puts together as it starts (the grass with its clumps, the curbs in the
# route's yellow) and writes them to the fixtures of the bake without Godot, whose tests hold it to them to the
# pixel.
#
#   game/recordings/bake/ask.sh
#
# Then tools/bake-atlases.sh --test-without-godot. Godot is started once, without a window; GODOT names it,
# `godot` by default. The project has to have been imported (tools/check.sh does it); no sheet need be baked.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
folder="$root/tools/bake-without-godot/tests/fixtures/composed"

usage() { sed -n '2,9s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    "") ;;
    *) echo "ask.sh: unknown argument: $1" >&2; usage >&2; exit 2 ;;
esac

mkdir -p "$folder"
"${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/bake/ask.gd -- "$folder" --no-save
for picture in grass_0 grass_7 curb_n_on_the_route curb_main_e_on_the_route; do
    if [[ ! -s "$folder/$picture.png" ]]; then
        echo "ask.sh: the old game did not answer to the end: $picture.png is not there" >&2
        exit 1
    fi
done
echo "ask.sh: $(find "$folder" -name '*.png' | wc -l) pictures in $folder"
