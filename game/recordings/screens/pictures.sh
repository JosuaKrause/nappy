#!/usr/bin/env bash
# Takes pictures of the old game's screens, to be looked at beside the new game's, in the same states and windows.
#
#   game/recordings/screens/pictures.sh FOLDER    # FOLDER gets WINDOW-NAME.png; it has to be empty or not there
#
# The new game's are taken by tools/painter-page/draw.mjs --screens, which names them the same way. Godot draws on a
# display of this script's own, by the processor, so that no window comes up; it needs xvfb-run. GODOT names Godot,
# `godot` by default. The project has to have been imported and its sheets baked (tools/check.sh does both).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

usage() { sed -n '2,8s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "pictures.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
if [[ $# -ne 1 ]]; then
    usage >&2
    exit 2
fi
mkdir -p "$1"
folder="$(cd "$1" && pwd)"
if [[ -n "$(ls -A "$folder")" ]]; then
    echo "pictures.sh: $folder is not empty" >&2
    exit 2
fi
LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe xvfb-run -a -s "-screen 0 2000x2000x24" timeout 600 "${GODOT:-godot}" --path "$root" \
    res://game/recordings/screens/pictures.tscn --audio-driver Dummy -- --no-save "$folder"
echo "pictures.sh: $(ls "$folder" | wc -l) pictures in $folder"
