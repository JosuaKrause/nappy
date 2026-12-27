#!/usr/bin/env bash
# Asks the old game how the walkers of its crowd walk, and writes it down for crates/crowd/src/walkers/body/tests.
#
#   game/recordings/crowd/ask.sh             # the small set, which stands beside the tests
#   game/recordings/crowd/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# Everything is asked twice, and written down only when both answers are the same. The checksums of the large set go to
# large.sha256 beside this script, so what changed shows in the diff. Then the tests are held to it, in game/, with the
# angles of the machine that answered:
#
#   OLD_GAME_WALKS=FOLDER cargo test --release -p crowd --features base/old-game-angles old_game
#
# With ONLY=NAME in the environment the runs whose name begins so are asked alone, once, into FOLDER, with no checksums:
# for looking at one. Godot is started without a window; GODOT names it, `godot` by default. The project has to have been
# imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/crowd/src/walkers/body/tests/walks"

usage() { sed -n '2,16s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
if [[ $# -gt 1 || ( $# -eq 0 && -n "${ONLY:-}" ) ]]; then
    usage >&2
    exit 2
fi
if [[ $# -eq 0 ]]; then
    size=small
    folder="$small"
else
    size=large
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    if [[ -z "${ONLY:-}" && -n "$(ls -A "$folder")" ]]; then
        echo "ask.sh: $folder is not empty" >&2
        exit 2
    fi
fi

# An error of a script leaves its function where it stands and the walk goes on, so it is no answer.
ask() {
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/crowd/ask.gd -- --no-save "$1" "$size" 2>&1 \
        | tee "$1/told"
    if grep -q 'SCRIPT ERROR' "$1/told"; then
        echo "ask.sh: a script stopped on an error; nothing is to be used" >&2
        exit 1
    fi
    rm "$1/told"
}

if [[ -n "${ONLY:-}" ]]; then
    ask "$folder"
    exit 0
fi
asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-crowd.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    ask "$asked/$time"
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
# Written over what is there: a walk of the small set that is no longer asked is taken out by hand.
mkdir -p "$folder"
cp "$asked/first"/* "$folder/"
if [[ $size == large ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *) > "$here/large.sha256"
fi
echo "ask.sh: $(ls "$folder" | wc -l) files in $folder"
