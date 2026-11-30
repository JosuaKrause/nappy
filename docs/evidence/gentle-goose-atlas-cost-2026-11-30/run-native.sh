#!/usr/bin/env bash
# Boots the game natively COUNT times and keeps, per boot, the run log's `atlas page` lines, the
# boot's own `[Main] N atlas pages held ...` line and the load average before the launch.
#
#   run-native.sh OUT_DIR MODE SCENARIO COUNT       MODE: headless | windowed
#                                                   SCENARIO: startup | escape
#                                                   COUNT: how many boots, 1 or more
#   e.g. run-native.sh /tmp/out headless startup 8
# Run it from a clean checkout of the revision under test, with the baked pages up to date
# (tools/check.sh bakes them). GODOT=/path/to/Godot overrides the engine. Never writes the save
# (--no-save). Output goes to OUT_DIR/<mode>-<scenario>-<n>.txt.
# -h and --help print this and exit 0.
set -euo pipefail
usage() { sed -n '2,/^set -/p' "$0" | sed '$d'; }
if [[ ${1:-} == "--help" || ${1:-} == "-h" ]]; then usage; exit 0; fi
if [[ $# -ne 4 ]]; then usage >&2; exit 2; fi
if [[ ! "$4" =~ ^[1-9][0-9]*$ ]]; then echo "bad COUNT $4: a whole number of boots, 1 or more" >&2; usage >&2; exit 2; fi
out="$1"; mode="$2"; scenario="$3"; count="$4"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
project="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
case "$mode" in
    headless) engine_flags=(--headless); rig_flags=() ;;
    # --after makes the run a rig: its window never takes the focus and the game quits itself.
    windowed) engine_flags=(--disable-vsync); rig_flags=(--after 4) ;;
    *) echo "bad MODE $mode" >&2; exit 2 ;;
esac
case "$scenario" in
    startup) game_flags=(--seed 1) ;;
    escape) game_flags=(--seed 1 --start-escape) ;;
    *) echo "bad SCENARIO $scenario" >&2; exit 2 ;;
esac
mkdir -p "$out"
for n in $(seq 1 "$count"); do
    load=$(uptime | sed 's/.*load averages*: //')
    stdout=$("$GODOT" "${engine_flags[@]}" --path "$project" --quit-after 240 -- --no-save "${rig_flags[@]}" "${game_flags[@]}" 2>&1 || true)
    log=$(printf '%s\n' "$stdout" | sed -n 's/^\[Telemetry\] //p' | head -1)
    {
        echo "# $mode $scenario run $n, load average before launch: $load"
        printf '%s\n' "$stdout" | grep -F 'atlas pages held' || echo "# no boot line"
        grep -F "atlas page '" "$log" || echo "# no page lines"
    } > "$out/$mode-$scenario-$n.txt"
done
