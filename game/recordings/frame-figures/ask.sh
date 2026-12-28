#!/usr/bin/env bash
# Asks the old game what the part `frame-figures` is held to, and writes its answers down for
# crates/frame-figures/tests/old_game: the record, the graph, the run log's frame lines, the trace, the bursts and the
# shots for times the script draws, and the debug view's lines of three recorded moments.
#
#   game/recordings/frame-figures/ask.sh             # the answers, which stand beside the tests
#   game/recordings/frame-figures/ask.sh FOLDER      # the same into FOLDER, which has to be empty or not there
#
# Everything is asked twice, and written down only when both answers are the same. Then the tests are held to it, in
# game/, with the angles of the machine that answered:
#
#   cargo test -p frame-figures --lib --features base/old-game-angles,old-game-angles old_game
#
# Godot is started without a window, once for each subject and time; GODOT names it, `godot` by default. The project has
# to have been imported and its sheets baked (tools/check.sh does both). No save and no log of the game is written.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

# Each is a name, the steps of the physics before the game is stopped and the dev flags of the run; `numbers` boots none.
subjects=(
    "numbers|0|"
    "moment-4242-5|540|--seed 4242 --day 5 --walk 3s8e3s"
    "moment-17-9|660|--seed 17 --day 9 --walk 2s6e4s4w --spawn event:pigeon_flock"
    "moment-90-14|600|--seed 90 --day 14 --walk 2s5w5s"
)

usage() { sed -n '2,15s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "ask.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
[[ $# -le 1 ]] || { usage >&2; exit 2; }
if [[ ! -d "$root/.godot/imported" ]] || ! "$root/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
    echo "ask.sh: this checkout is not imported and baked; run tools/check.sh first" >&2
    exit 2
fi
if [[ $# -eq 0 ]]; then
    folder="$root/game/crates/frame-figures/tests/old_game/answers"
    mkdir -p "$folder"
else
    mkdir -p "$1"
    folder="$(cd "$1" && pwd)"
    [[ -z "$(ls -A "$folder")" ]] || { echo "ask.sh: $folder is not empty" >&2; exit 2; }
fi

asked="$(mktemp -d "${TMPDIR:-/tmp}/ask-frame-figures.XXXXXX")"
trap '[[ -n "$asked" && -d "$asked" ]] && rm -rf -- "$asked"' EXIT
for time in first second; do
    mkdir "$asked/$time"
    for subject in "${subjects[@]}"; do
        IFS='|' read -r name steps flags <<<"$subject"
        echo "== $name, the $time time"
        read -r -a words <<<"$flags"
        kind=numbers
        if [[ "$name" != numbers ]]; then
            kind=moment
            words+=(--invincible --screenshot unused.png --after 600)
        fi
        FF_SUBJECT="$kind" FF_STEPS="$steps" FF_OUT="$asked/$time/$name.txt" timeout -k 5 900 "${GODOT:-godot}" \
            --headless --fixed-fps 30 --path "$root" res://game/recordings/frame-figures/ask.tscn -- --no-save \
            "${words[@]}" >"$asked/$name.$time.log" 2>&1 || { tail -30 "$asked/$name.$time.log" >&2; exit 1; }
        # A script that stops on an error may still end with 0, so the last line is asked for.
        if [[ "$(tail -n 1 "$asked/$time/$name.txt" 2>/dev/null)" != done ]] \
                || grep -q "SCRIPT ERROR\|Parse Error" "$asked/$name.$time.log"; then
            grep -m 20 -A5 "ERROR" "$asked/$name.$time.log" >&2 || tail -30 "$asked/$name.$time.log" >&2
            echo "ask.sh: the old game did not answer everything; nothing was written down" >&2
            exit 1
        fi
    done
done
if ! diff -rq "$asked/first" "$asked/second"; then
    echo "ask.sh: the old game answered otherwise the second time; nothing was written down" >&2
    exit 1
fi
cp "$asked/first"/* "$folder/"
echo "ask.sh: $(ls "$folder" | wc -l) files in $folder"
