#!/usr/bin/env bash
# Asks the old game what the crate `the-event-manager` is held to where no recorded walk comes, and writes its answers
# down for crates/the-event-manager/src/manager/tests/old_game.
#
#   game/recordings/the-event-manager/ask.sh
#
# On a drawn street: whether a plan may set off, what comes again, how the escape and a scene's recipe begin, what the
# opening shot stands and which rider is the pelican (street.gd). In four real cities: the tiles a tag may stand on and
# every sheet that hangs after a morning (walls.gd). Everything is asked twice, and written down only when both answers
# are the same. Then `tools/game.sh check the-event-manager` holds the crate to it. Godot is started without a window,
# once for each subject and time; GODOT names it, `godot` by default. The project has to have been imported and its
# sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
answers="$root/game/crates/the-event-manager/src/manager/tests/old_game"
subjects=(street walls)

usage() { sed -n '2,13s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
esac
if [[ $# -ne 0 ]]; then
    echo "ask.sh: unknown argument: $1" >&2
    usage >&2
    exit 2
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-the-event-manager.XXXXXX")"
trap 'rm -rf "${asked:?}"' EXIT
for time in first second; do
    mkdir "$asked/$time" "$asked/$time-scratch"
    for subject in "${subjects[@]}"; do
        echo "== $subject, the $time time"
        "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/the-event-manager/ask.gd -- \
            "$asked/$time" "$asked/$time-scratch" "$subject" --no-save
        # A script that stops on an error still ends with 0, so what says it went through is asked for by name.
        if [[ ! -s "$asked/$time-scratch/done-$subject" ]]; then
            echo "ask.sh: the old game did not answer everything; nothing was written down" >&2
            exit 1
        fi
    done
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$answers"
cp "$asked/first"/* "$answers/"
echo "ask.sh: $(ls "$answers" | wc -l) files in $answers"
