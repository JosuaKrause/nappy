#!/usr/bin/env bash
# What a measurement owes the machine it runs on: a reading of the CPU load and memory pressure
# before the run and after it, a warning when either is high, and both kept beside the record.
# Sourced by tools/run.sh and tools/shot.sh; tools/measure-ground-frames.sh calls the same tool.
#
# A frame time moves with what else the machine is doing (the tick-frame mean moved about 4 ms
# with load alone), so a number is read with its load. It never blocks the run: the player was not
# sure a busy machine should stop a measurement, so this warns and carries on. Environment:
#   QUIET_MACHINE_WAIT=SECONDS  wait up to that long for a quiet machine first (default 0: none)
#   QUIET_MACHINE=off           take no readings at all
# The reading is printed to stderr, which is the run's log beside the line that names the record,
# and written as <record>.machine-before.json and <record>.machine-after.json beside the record
# the run itself printed the path of ("Frame record: <path>" / "Frame trace: <path>"), which the
# caller tees into QUIET_MACHINE_GAME_LOG, so a sibling's record in the same folder is never taken.

# True when the forwarded flags start a frame-timing measurement.
measuring_flag_present() {
    local arg
    for arg in "$@"; do
        case "$arg" in
            --frame-record|--frame-trace) return 0 ;;
        esac
    done
    return 1
}

# The scratch folder of this shell's own readings, empty until `quiet_machine_before` makes one: a
# value inherited from the environment names a folder this run did not make, and is not removed.
QUIET_MACHINE_DIR=""

# quiet_machine_before PROJECT_DIR: the reading before the run, kept in QUIET_MACHINE_DIR. Sets
# QUIET_MACHINE_GAME_LOG, the file the caller tees the game's output into, which is where the run
# itself names the record it wrote.
quiet_machine_before() {
    [[ "${QUIET_MACHINE:-}" != off ]] || return 0
    local project="$1" wait_args=()
    QUIET_MACHINE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/quiet-machine.XXXXXX")" || return 0
    QUIET_MACHINE_GAME_LOG="$QUIET_MACHINE_DIR/game.log"
    [[ "${QUIET_MACHINE_WAIT:-0}" == 0 ]] || wait_args=(--wait --timeout "$QUIET_MACHINE_WAIT")
    # ${arr[@]+...}: an empty array is an unbound variable under set -u in macOS's bash 3.2.
    (cd "$project" && uv run --quiet python tools/machine-quiet.py ${wait_args[@]+"${wait_args[@]}"} \
        --record "$QUIET_MACHINE_DIR/before.json") >&2 || true
}

# Removes the readings' scratch folder, for the caller's EXIT trap: `quiet_machine_after` removes it
# at the end of a run that got that far, and a run stopped before it would leave the folder behind.
quiet_machine_cleanup() {
    [[ -z "${QUIET_MACHINE_DIR:-}" ]] || rm -rf "$QUIET_MACHINE_DIR"
}

# The path the game printed for the record or trace this run wrote ("Frame record: <path>" or
# "Frame trace: <path>"), the last one in the log; empty when it printed none.
quiet_machine_record_from_log() {
    [[ -f "$1" ]] || return 0
    sed -n -e 's/^Frame record: //p' -e 's/^Frame trace: //p' "$1" | tail -n 1 || true
}

# quiet_machine_after PROJECT_DIR: the reading after the run, and both beside the record this run
# printed the path of. Never fails the run it follows.
quiet_machine_after() {
    [[ "${QUIET_MACHINE:-}" != off && -n "${QUIET_MACHINE_DIR:-}" ]] || return 0
    local project="$1" record="" _
    echo "machine after the run:" >&2
    (cd "$project" && uv run --quiet python tools/machine-quiet.py \
        --record "$QUIET_MACHINE_DIR/after.json") >&2 || true
    # The game's output reaches the log through tee, which may lag the game's exit by a moment.
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        record="$(quiet_machine_record_from_log "$QUIET_MACHINE_GAME_LOG")"
        [[ -z "$record" ]] || break
        sleep 0.2
    done
    if [[ -n "$record" && -d "$(dirname "$record")" ]] \
        && cp "$QUIET_MACHINE_DIR/before.json" "${record%.json}.machine-before.json" 2>/dev/null \
        && cp "$QUIET_MACHINE_DIR/after.json" "${record%.json}.machine-after.json" 2>/dev/null; then
        echo "machine readings kept beside ${record}: .machine-before.json and .machine-after.json" >&2
    else
        echo "machine readings: this run printed no record or trace path to keep them beside (see above)" >&2
    fi
    rm -rf "$QUIET_MACHINE_DIR" || true
    return 0
}
