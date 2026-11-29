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
# and written as <record>.machine-before.json and <record>.machine-after.json beside the newest
# frame record or frame trace the run wrote (the game picks that file's name, so the sidecars are
# named after it once it exists).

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

# The folders the game writes its frame records and traces to on the desktop.
quiet_machine_record_dirs() {
    local base="${QUIET_MACHINE_USERDATA:-$HOME/Library/Application Support/Godot/app_userdata/Nappy}"
    printf '%s\n' "$base/frame-records" "$base/frame-traces"
}

# quiet_machine_before PROJECT_DIR: the reading before the run, kept in QUIET_MACHINE_DIR.
quiet_machine_before() {
    [[ "${QUIET_MACHINE:-}" != off ]] || return 0
    local project="$1" wait_args=()
    QUIET_MACHINE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/quiet-machine.XXXXXX")"
    [[ "${QUIET_MACHINE_WAIT:-0}" == 0 ]] || wait_args=(--wait --timeout "$QUIET_MACHINE_WAIT")
    touch "$QUIET_MACHINE_DIR/start"
    (cd "$project" && uv run --quiet python tools/machine-quiet.py "${wait_args[@]}" \
        --record "$QUIET_MACHINE_DIR/before.json") >&2 || true
}

# quiet_machine_after PROJECT_DIR: the reading after the run, and both beside the record it wrote.
quiet_machine_after() {
    [[ "${QUIET_MACHINE:-}" != off && -n "${QUIET_MACHINE_DIR:-}" ]] || return 0
    local project="$1" dir record="" candidate
    echo "machine after the run:" >&2
    (cd "$project" && uv run --quiet python tools/machine-quiet.py \
        --record "$QUIET_MACHINE_DIR/after.json") >&2 || true
    while IFS= read -r dir; do
        [[ -d "$dir" ]] || continue
        candidate="$(find "$dir" -maxdepth 1 -name '*.json' ! -name '*.machine-*' \
            -newer "$QUIET_MACHINE_DIR/start" -print 2>/dev/null | head -1)"
        [[ -z "$candidate" ]] || record="$candidate"
    done < <(quiet_machine_record_dirs)
    if [[ -n "$record" ]]; then
        cp "$QUIET_MACHINE_DIR/before.json" "${record%.json}.machine-before.json"
        cp "$QUIET_MACHINE_DIR/after.json" "${record%.json}.machine-after.json"
        echo "machine readings kept beside ${record}: .machine-before.json and .machine-after.json" >&2
    else
        echo "machine readings: no frame record or trace written by this run to keep them beside" >&2
    fi
    rm -rf "$QUIET_MACHINE_DIR"
}
