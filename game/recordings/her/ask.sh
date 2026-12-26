#!/usr/bin/env bash
# Walks her through the old game with held keys and writes down where she, her camera and the baby's meters are at each
# step, for crates/the-game/tests/her_walks.
#
#   game/recordings/her/ask.sh             # the small set, which stands beside the tests
#   game/recordings/her/ask.sh FOLDER      # the large one, twenty walks of two minutes, into FOLDER, empty or not there
#
# It is asked twice, and written down only when both answers are the same. The checksums of the large set go to
# large.sha256 beside this script, so what changed shows in the diff. Then the tests are held to it, in game/, with the
# angles of the machine that answered; OLD_GAME_ANSWERS names the folder of a large set:
#
#   cargo test -p the-game --features base/old-game-angles,the-game/old-game-angles --test her_walks
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p the-game \
#       --features base/old-game-angles,the-game/old-game-angles --test her_walks
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to have been imported and its
# sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/the-game/tests/her_walks/answers"

usage() { sed -n '2,18s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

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
    files=(walks made)
else
    size=large
    files=(long4242 long777)
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    if [[ -n "$(ls -A "$folder")" ]]; then
        echo "ask.sh: $folder is not empty" >&2
        exit 2
    fi
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-her.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    # A tick a frame, however fast the machine is.
    "${GODOT:-godot}" --headless --fixed-fps 30 --path "$root" --script res://game/recordings/her/ask.gd -- \
        "$asked/$time" "$size" --no-save
    for file in "${files[@]}"; do
        [[ -s "$asked/$time/$file.answers" ]] || { echo "ask.sh: the old game did not answer $file" >&2; exit 1; }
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
echo "ask.sh: $(cat "$folder"/*.answers | wc -l) lines in $folder"
