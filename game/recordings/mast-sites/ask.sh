#!/usr/bin/env bash
# Asks the old game where the loudspeaker masts of the cities of 200 seeds stand, and writes the answer down for the
# tests of the root's city.
#
#   game/recordings/mast-sites/ask.sh
#
# The answer is game/crates/the-game/src/city/tests/mast_sites.txt. It is asked twice, and written down only when both
# answers are the same. Godot is started without a window, once each time; GODOT names it, `godot` by default. The project
# has to have been imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
answer="$root/game/crates/the-game/src/city/tests/mast_sites.txt"

usage() { sed -n '2,9s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
esac
if [[ $# -gt 0 ]]; then
    echo "ask.sh: takes no arguments; got: $*" >&2
    usage >&2
    exit 2
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-mast-sites.XXXXXX")"
trap 'rm -rf "${asked:?}"' EXIT
for time in first second; do
    echo "== the $time time"
    "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/mast-sites/ask.gd -- "$asked/$time"
    # A script that stops on an error still ends with 0, so the answer is asked for by name.
    if [[ ! -s "$asked/$time" ]]; then
        echo "ask.sh: the old game did not answer; nothing was written down" >&2
        exit 1
    fi
done
if ! cmp -s "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$(dirname "$answer")"
cp "$asked/first" "$answer"
echo "ask.sh: $(wc -l < "$answer") cities in $answer"
