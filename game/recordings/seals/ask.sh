#!/usr/bin/env bash
# Asks the old game for the seals of the last night (the second part of the escape) of one city, and writes its answer
# down for crates/seals/tests/old_game/escape, which the recorded dawns do not reach: no run of theirs goes past the last
# day.
#
#   game/recordings/seals/ask.sh
#
# The old game is asked twice, and its answer is written down only when both are the same. Godot is started without a
# window; GODOT names it, `godot` by default. The project has to have been imported and its sheets baked
# (tools/check.sh does both).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/seals/tests/old_game/escape"

usage() { sed -n '2,10s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
esac
if [[ $# -ne 0 ]]; then
    usage >&2
    exit 2
fi

# A tree's ground follows from its picture's size, so a city made on unbaked or stale sheets is wrong without a word.
if ! "$root/tools/bake-atlases.sh" --check >/dev/null; then
    echo "ask.sh: the sheets are not baked from this tree: run tools/check.sh first" >&2
    exit 1
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-seals.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    log="$asked/$time.log"
    # The engine goes on after an error, so an error it prints fails the asking.
    if ! "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/seals/ask.gd -- \
            "$asked/$time" --no-save >"$log" 2>&1 || grep -qE '^(SCRIPT )?ERROR' "$log"; then
        grep -E -A4 'ERROR|FAULT' "$log" | head -40 >&2 || true
        echo "ask.sh: the old game was not asked" >&2
        exit 1
    fi
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$small"
cp "$asked/first"/* "$small/"
echo "ask.sh: $(ls "$small" | wc -l) files in $small, $(du -sh "$small" | cut -f1)"
