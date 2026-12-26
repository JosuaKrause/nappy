#!/usr/bin/env bash
# Asks the old game what the crate `city-dressing` is held to, and writes its answers down for its tests.
#
#   game/recordings/city-dressing/ask.sh     # into game/crates/city-dressing/tests/old_game/
#
# Everything is asked twice, and written down only when both answers are the same. Then the tests are held to it,
# in game/:
#
#   cargo test --release -p city-dressing
#
# Godot is started without a window, once each time; GODOT names it, `godot` by default. The project has to have been
# imported and its sheets baked (tools/check.sh does both): ask.gd refuses to ask otherwise.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/city-dressing/tests/old_game"

usage() { sed -n '2,11s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
esac
if [[ $# -gt 0 ]]; then
    echo "ask.sh: unknown argument: $1" >&2
    usage >&2
    exit 2
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-dressing.XXXXXX")"
trap 'rm -rf "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    echo "== the $time time"
    log="$asked/$time.log"
    if ! "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/city-dressing/ask.gd -- \
            "$asked/$time" --no-save >"$log" 2>&1 || grep -qE '^(SCRIPT )?ERROR' "$log"; then
        grep -E -A4 'ERROR|ask\.gd' "$log" | head -40 >&2
        echo "ask.sh: the asking failed" >&2
        exit 1
    fi
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
mkdir -p "$small"
rm -f "$small"/*.txt
cp "$asked/first"/*.txt "$small/"
echo "ask.sh: $(ls "$small" | wc -l) files, $(du -sh "$small" | cut -f1) in $small"
