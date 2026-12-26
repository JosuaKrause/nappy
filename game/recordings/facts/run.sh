#!/usr/bin/env bash
# Asks the old game what a run answers, and writes its answers down for the test of `facts` that reads them.
#
#   game/recordings/facts/run.sh                          # the small set, which stands beside the test
#   game/recordings/facts/run.sh FOLDER [SEEDS [STEPS]]   # a large one into FOLDER, 40 runs of 400 calls by default
#
# Then the test is held to a large one with:
#
#   OLD_GAME_RUN=FOLDER/run.json cargo test --release -p facts --test run_old_game
#
# Godot is started once, without a window; GODOT names it, `godot` by default. The project has to have been imported.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
small="$root/game/crates/facts/tests/old_run"

usage() { sed -n '2,12s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    -*) echo "run.sh: unknown flag: $1" >&2; usage >&2; exit 2 ;;
esac
seeds="${2:-40}"
steps="${3:-400}"
if [[ $# -gt 3 || ! "$seeds" =~ ^[1-9][0-9]*$ || ! "$steps" =~ ^[1-9][0-9]*$ ]]; then
    usage >&2
    exit 2
fi
if [[ $# -eq 0 ]]; then
    folder="$small"
    seeds=6
    steps=25
else
    folder="$1"
fi
mkdir -p "$folder"
folder="$(cd "$folder" && pwd)"

# A checkout whose sheets are not baked answers without saying that things have no body, so it is not asked.
if ! "$root/tools/bake-atlases.sh" --check >/dev/null; then
    echo "run.sh: the sheets are not baked here; run tools/bake-atlases.sh first" >&2
    exit 1
fi

"${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/facts/run.gd -- \
    "$folder/run.json" "$seeds" "$steps"
(cd "$folder" && sha256sum run.json)
