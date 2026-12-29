#!/usr/bin/env bash
# Has the old game play one walk and write it down step by step, in the form of README.md beside this script.
#
# usage:
#   game/recordings/steps/record.sh FILE NAME [--steps N] [--whole FROM-TO [--of N]] [--once] [--log] [--run SAVE] [--past N] [--then KEYS [--from N]] -- DEV FLAGS...
#   game/recordings/steps/record.sh small [FOLDER]    # the walks of small.tsv, packed, in place of those checked in
#   game/recordings/steps/record.sh alone NAME [--steps N] -- DEV FLAGS...
#   game/recordings/steps/record.sh moments FILE NAME [--steps N] [--run SAVE [--after STANDS]] [--past N] [--then KEYS [--from N]] -- DEV FLAGS...
#
# FILE is written, and beside it FILE.sent, what the resistance sent among the live events (README.md), FILE.plans.txt,
# all that is planned and shut anywhere in the city as it begins and ends, and where the day ends the walk FILE.run.json,
# the run it leaves as a save has it.
# NAME stands in FILE's head as the walk's. The dev flags are the game's own (tools/run.sh --help lists
# them); one it does not know is refused. The walk goes from the first step of the day to the one in which the day ends.
#
#   --steps N         end the walk after N steps
#   --whole FROM-TO   write these steps whole, to name what a comparison found
#   --of N            the whole walk has N steps: stop behind the last whole one
#   --log             write FILE.log.txt too, the lines of the old game's run log: `steps play --log` writes the new one's
#   --run SAVE        walk the day the save is in, on what it says of the run: a morning after FILE.run.json of the day before,
#                     or the escape where the save stands in it
#   --past N          go on past N lost sections of the escape, each tried again from its start
#   --then KEYS       what is pressed once --route has come to its last target, in the words of --walk (2s1.5E3p); a target
#                     may be tile:97x113, wait:9 (seconds) or boom:88x107 (until that boom is up) too, which the game's own
#                     --route does not know
#   --from N          press them from step N on, wherever --route or the way out of the escape's building is by then
#   --once            play it once; without it, twice, and FILE is written only where both files are the same
#
# `alone` plays the walk with the recorder and without it, and holds the last step of both against each other: the
# recorder changes nothing.
#
# `moments` plays the walk once without the recorder's ears and has ../moments/count.gd look on: FILE.met.tsv, FILE.facts.tsv
# and FILE.stands.json are written, and FILE with the last step alone, which says whether it is the walk that was recorded
# (last_step.py). STANDS is the .stands.json of the walk whose run it begins on.
#
# The same bytes come from the same machine alone: another system's sines may end on another digit.
#
# Godot is started without a window; GODOT names it, `godot` by default. The project has to be imported and its sheets
# baked: tools/check.sh does both. No save and no log of the game is written.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
PROJECT_DIR="$root"
# shellcheck source=tools/lib_dev_flags.sh
source "$root/tools/lib_dev_flags.sh"

usage() { sed -n '2,43s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }
refuse() { echo "record.sh: $1" >&2; usage >&2; exit 2; }

last=0 whole="" of=0 times=2 log=0 run="" past=0 moments="" after="" then="" from=0
flags=()
# The flags of the script up to `--`, then the game's.
read_the_flags() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --steps|--of|--past|--from) [[ "${2:-}" =~ ^[1-9][0-9]*$ ]] || refuse "$1 takes a number"
                case "$1" in --steps) last="$2" ;; --of) of="$2" ;; --from) from="$2" ;; *) past="$2" ;; esac
                shift 2 ;;
            --whole) [[ "${2:-}" =~ ^[1-9][0-9]*-[1-9][0-9]*$ && "${2%-*}" -le "${2#*-}" ]] || refuse "--whole takes FROM-TO"
                whole="$2"; shift 2 ;;
            --once) times=1; shift ;;
            --log) log=1; shift ;;
            --run) [[ -s "${2:-}" ]] || refuse "--run takes a save that is there"
                run="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"; shift 2 ;;
            --after) [[ -s "${2:-}" ]] || refuse "--after takes what a walk before left"
                after="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"; shift 2 ;;
            --then) [[ "${2:-}" =~ ^([0-9.]+([a-zA-Z]|@[0-9]+@))+$ ]] || refuse "--then takes the words of --walk"
                then="$2"; shift 2 ;;
            --) shift; flags=("$@"); break ;;
            *) refuse "unknown word: $1" ;;
        esac
    done
    [[ ${#flags[@]} -gt 0 ]] || refuse "no dev flags: a walk needs a seed and a day at the least"
    [[ -z "$after" || -n "$moments" && -n "$run" ]] || refuse "--after goes with moments and --run"
    [[ -z "$then" || " ${flags[*]} " == *" --route "* ]] || refuse "--then goes with --route"
    [[ "$from" == 0 || -n "$then" ]] || refuse "--from goes with --then"
    [[ "$of" == 0 || -n "$whole" ]] || refuse "--of goes with --whole"
    { validate_dev_flags "${flags[@]}" && reject_input_flag_without_carrier "" "${flags[@]}"; } || refuse "a dev flag is not right"
}

ready() {
    if [[ ! -d "$root/.godot/imported" ]] || ! "$root/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
        echo "record.sh: this checkout is not imported and baked; run tools/check.sh first" >&2
        exit 2
    fi
}

# One play of the walk into $1, with the recorder or, where $3 is 1, without it.
play() {
    local file="$1" name="$2" alone="${3:-0}" code=0 fps=30
    [[ " ${flags[*]} " == *" --recipe "* ]] && fps=60
    STEPS_LOG="$([[ "$log" == 0 ]] || echo "$file.log.txt")" STEPS_RUN="$run" STEPS_OUT="$file" STEPS_WALK="$name" STEPS_FLAGS="${flags[*]}" STEPS_LAST="$last" STEPS_WHOLE="$whole" STEPS_OF="$of" STEPS_PAST="$past" STEPS_THEN="$then" STEPS_THEN_FROM="$from" \
        STEPS_ALONE="$alone" STEPS_MOMENTS="$moments" STEPS_MOMENTS_AFTER="$after" timeout 7200 "${GODOT:-godot}" --headless --path "$root" --fixed-fps "$fps" \
        --log-file "$file.godot.log" res://game/recordings/steps/record.tscn -- --no-save --no-telemetry "${flags[@]}" \
        >"$file.log" 2>&1 &
    local game=$!
    # A script that breaks leaves the game standing, with nobody to end it.
    while kill -0 "$game" 2>/dev/null; do
        if grep -q 'SCRIPT ERROR' "$file.log" 2>/dev/null; then kill "$game" 2>/dev/null || true; fi
        sleep 0.5
    done
    wait "$game" || code=$?
    # What the engine still holds as it is quit in mid-walk is no fault of the walk.
    if [[ $code -ne 0 ]] || grep -E 'SCRIPT ERROR|Parse Error|^ERROR' "$file.log" | grep -qv 'resources still in use at exit' || [[ ! -s "$file" ]]; then
        echo "record.sh: the walk $name was not written (exit $code):" >&2
        grep -E 'ERROR|Error|steps:' "$file.log" | head -20 >&2
        return 1
    fi
    grep '^steps:' "$file.log"
}

work="$(mktemp -d "${TMPDIR:-/tmp}/record-steps.XXXXXX")"
trap 'rm -rf "$work"' EXIT

# Plays a walk $times times and moves it to $1.
record() {
    local file="$1" name="$2"
    play "$work/first" "$name"
    if [[ $times -eq 2 ]]; then
        play "$work/second" "$name" >/dev/null
        if ! cmp "$work/first" "$work/second" || ! cmp "$work/first.sent" "$work/second.sent" \
            || ! cmp "$work/first.plans.txt" "$work/second.plans.txt" \
            || { [[ -e "$work/first.run.json" ]] && ! cmp "$work/first.run.json" "$work/second.run.json"; }; then
            echo "record.sh: the old game walked $name otherwise the second time; nothing was written down" >&2
            return 1
        fi
    fi
    mv "$work/first" "$file"
    mv "$work/first.sent" "$file.sent"
    mv "$work/first.plans.txt" "$file.plans.txt"
    [[ ! -e "$work/first.run.json" ]] || mv "$work/first.run.json" "$file.run.json"
    [[ "$log" == 0 ]] || mv "$work/first.log.txt" "$file.log.txt"
    echo "record.sh: $file, $(wc -c <"$file") bytes"
}

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    "") refuse "nothing asked" ;;
    -*) refuse "unknown flag: $1" ;;
    small)
        [[ $# -le 2 && "${2:-}" != -* ]] || refuse "small takes a folder at the most"
        folder="${2:-$here/small}"
        ready
        mkdir -p "$folder"
        while IFS=$'\t' read -r name steps how; do
            [[ "$name" == "#"* || "$name" == walk ]] && continue
            last="$steps" log=1
            read -ra flags <<<"$how"
            record "$work/$name.walk" "$name" </dev/null
            gzip -9 -n -c "$work/$name.walk" >"$folder/$name.walk.gz"
            mv "$work/$name.walk.sent" "$folder/$name.sent"
            gzip -9 -n -c "$work/$name.walk.log.txt" >"$folder/$name.log.gz"
        done <"$here/small.tsv"
        ;;
    alone)
        [[ $# -ge 2 && "$2" != -* ]] || refuse "alone takes the walk's name"
        name="$2"
        read_the_flags "${@:3}"
        ready
        play "$work/with" "$name"
        play "$work/without" "$name" 1
        # Behind the head: the last step of the one, and the one step of the other, from `her` on, since what is given and
        # what was told is heard and not read.
        python3 "$here/last_step.py" "$work/with" "$work/without"
        ;;
    moments)
        [[ $# -ge 3 && "$2" != -* && "$3" != -* ]] || refuse "moments takes a file and the walk's name"
        file="$2" name="$3"
        [[ -d "$(dirname "$file")" ]] || refuse "no such folder: $(dirname "$file")"
        moments="$(cd "$(dirname "$file")" && pwd)/$(basename "$file")"
        read_the_flags "${@:4}"
        ready
        play "$work/counted" "$name" 1
        mv "$work/counted" "$file"
        [[ ! -e "$work/counted.run.json" ]] || mv "$work/counted.run.json" "$file.run.json"
        ;;
    *)
        [[ $# -ge 2 && "$2" != -* ]] || refuse "a file and the walk's name are needed"
        file="$1" name="$2"
        read_the_flags "${@:3}"
        [[ -d "$(dirname "$file")" ]] || refuse "no such folder: $(dirname "$file")"
        ready
        record "$file" "$name"
        ;;
esac
