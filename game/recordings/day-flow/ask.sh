#!/usr/bin/env bash
# Asks the old game what a day's begin and end do, and writes its answers down for crates/day-flow/tests/old_game:
#
#   - its opening shot, its beat on a loss and its morning fade, asked one by one (`ask.gd`);
#   - the order in which its day director starts a walk (`starts.gd`);
#   - short days played through the game itself, step by step (`days.gd`, the cases of `days.tsv`).
#
#   game/recordings/day-flow/ask.sh             # the small set, which stands beside the tests
#   game/recordings/day-flow/ask.sh FOLDER      # the large one, into FOLDER, which has to be empty or not there
#
# Everything is asked twice, and written down only when both answers are the same. The checksum of the large set goes to
# large.sha256 beside this script. Then the tests are held to it, in game/, with the angles of the machine that answered:
#
#   OLD_GAME_ANSWERS=FOLDER cargo test --release -p day-flow \
#       --features base/old-game-angles,day-flow/old-game-angles --test old_game
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to have been imported and its
# sheets baked (tools/check.sh does both).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

usage() { sed -n '2,20s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
if [[ $# -gt 1 ]]; then
    usage >&2
    exit 2
fi
if [[ ! -d "$root/.godot/imported" ]] || ! "$root/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
    echo "ask.sh: this checkout is not imported and baked; run tools/check.sh first" >&2
    exit 2
fi
if [[ $# -eq 0 ]]; then
    size=small
    folder="$root/game/crates/day-flow/tests/old_game/answers"
else
    size=large
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    if [[ -n "$(ls -A "$folder")" ]]; then
        echo "ask.sh: $folder is not empty" >&2
        exit 2
    fi
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-day-flow.XXXXXX")"
trap 'rm -rf "$asked"' EXIT

# One run of Godot without a window: the scene $1, then the game's own words. Its log goes to $2. A script that breaks
# leaves the engine standing with nobody to end it, so this run is ended as soon as one does.
play() {
    local scene="$1" log="$2" code=0
    shift 2
    timeout -k 5 900 "${GODOT:-godot}" --headless --fixed-fps 30 --path "$root" "res://game/recordings/day-flow/$scene" \
        -- "$@" >"$log" 2>&1 &
    local game=$!
    while kill -0 "$game" 2>/dev/null; do
        if grep -q 'SCRIPT ERROR' "$log" 2>/dev/null; then kill "$game" 2>/dev/null || true; fi
        sleep 0.5
    done
    wait "$game" || code=$?
    # What the engine still holds as it is quit in mid-walk is no fault of the walk.
    if [[ $code -ne 0 ]] || grep -E 'SCRIPT ERROR|Parse Error|^ERROR' "$log" | grep -qv 'resources still in use at exit'; then
        cat "$log" >&2
        return 1
    fi
}

for time in first second; do
    mkdir "$asked/$time" "$asked/log-$time"
    echo "== the $time time"
    play ask.tscn "$asked/log-$time/one" "$asked/$time" "$size"
    DAYS_OUT="$asked/$time/starts.answers" play starts.tscn "$asked/log-$time/starts"
    while IFS=$'\t' read -r name what which flags; do
        [[ "$name" == "#"* || -z "$name" ]] && continue
        [[ "$size" == small && "$which" != small ]] && continue
        read -ra words <<<"$flags"
        DAYS_OUT="$asked/$time/$name.days" DAYS_CASE="$what" play days.tscn "$asked/log-$time/$name" \
            --no-save --no-telemetry "${words[@]}" </dev/null
        [[ -s "$asked/$time/$name.days" ]] || { cat "$asked/log-$time/$name" >&2; exit 1; }
    done <"$here/days.tsv"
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
echo "ask.sh: $(cat "$folder"/* | wc -l) lines in $folder"
