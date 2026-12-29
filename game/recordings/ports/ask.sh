#!/usr/bin/env bash
# Asks the old game what the rules `ports` holds come to, and writes the answers down for the crate's tests.
#
# usage: game/recordings/ports/ask.sh
#
# The old game is asked twice and the two answers are compared; they are written to
# game/crates/ports/tests/old_game/answers only when they are the same. Each file is one case a line, the words
# apart by blanks, every number by its bits: 16 hex digits for a float, 8 for each part of a place.
# Godot is found as `godot` or as GODOT names it; run it through the machine's gate where there is one. The
# checkout's sheets have to be baked (tools/check.sh does it).
#
# flags: --help, -h
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
answers="$root/game/crates/ports/tests/old_game/answers"
subjects=(numbers wish impact lines city lands mark fire)

usage() { sed -n '2,12s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    "") ;;
    *) echo "ask.sh: unknown argument: $1" >&2; usage >&2; exit 2 ;;
esac

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-ports.XXXXXX")"
trap 'rm -rf "${asked:?}"' EXIT

for time in first second; do
    mkdir "$asked/$time"
    for subject in "${subjects[@]}"; do
        echo "== $subject, the $time time"
        "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/ports/ask.gd -- \
            "$subject" "$asked/$time" --no-save
        test -s "$asked/$time/$subject.txt"
    done
done

if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi

mkdir -p "$answers"
cp "$asked/first"/*.txt "$answers/"
echo "ask.sh: $(du -sh "$answers" | cut -f1) in $answers"
