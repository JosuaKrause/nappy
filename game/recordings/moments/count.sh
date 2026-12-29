#!/usr/bin/env bash
# Counts which moments of game/recordings/moments.tsv the walks of the old game come to (count.gd).
# usage:
#   game/recordings/moments/count.sh all FOLDER       # every walk that walks.tsv says is `walked`, then the summary
#   game/recordings/moments/count.sh some FOLDER NAME...   # those of them that are named
#   game/recordings/moments/count.sh walk FOLDER NAME STEPS [dev flags...]   # one walk of your own
#   game/recordings/moments/count.sh log FOLDER NAME RUNLOG                  # one run log, without the game
#   game/recordings/moments/count.sh summary FOLDER   # merge what FOLDER holds
#   game/recordings/moments/count.sh claims FOLDER    # hold what walks.tsv says each walk meets against FOLDER
#   game/recordings/moments/count.sh compared FOLDER RECORDINGS [NAME...]   # every walk both games are compared on, step by
#       step: how many moments they meet, which they do not, and what would meet it (compared.py; `compared --help`)
#   game/recordings/moments/count.sh check            # try each moment's sign on the case in which it must not come
#
# STEPS is the number of physics steps (30 a second, 60 in a scene recipe) after which the game is quit; 0 lets
# it end itself. The dev flags are the game's own (tools/run.sh --help lists them); one it does not know is refused.
# FOLDER gets NAME.met.tsv, NAME.facts.tsv and NAME.log per walk, and summary.tsv: every moment, the walk
# that came to it first by name, at which step and day, and by which fact. GODOT names the binary, `godot` by
# default. The project has to be imported and its sheets baked: tools/check.sh does both. No save is written, and
# Godot's own log goes to FOLDER, not to the player's folder.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
list="$root/game/recordings/moments.tsv"
walks="$root/game/recordings/walks.tsv"
PROJECT_DIR="$root"
# shellcheck source=tools/lib_dev_flags.sh
source "$root/tools/lib_dev_flags.sh"

usage() { sed -n '2,21s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }
die() { echo "count.sh: $1" >&2; usage >&2; exit 2; }

# The walks that stand as `walked`, one a line: name, steps, how.
walked() { awk -F'\t' '/^#/ { next } !cols { for (i = 1; i <= NF; i++) at[$i] = i; cols = 1; next }
    $at["stands"] == "walked" { print $at["walk"] "\t" $at["steps"] "\t" $at["how"] }' "$walks"; }

if [[ "${1:-}" == compared ]]; then exec "$here/compared.py" "${@:2}"; fi
for word in "$@"; do
    [[ "$word" == --help || "$word" == -h ]] && { usage; exit 0; }
done
case "${1:-}" in
    all|summary|claims) [[ $# -eq 2 ]] || die "$1 takes one folder" ;;
    check) [[ $# -eq 1 ]] || die "check takes nothing" ;;
    some) [[ $# -ge 3 ]] || die "some takes a folder and names of walks"
        for name in "${@:3}"; do
            walked | cut -f1 | grep -qxF -- "$name" || die "no walk of walks.tsv that is walked: $name"
        done ;;
    walk) [[ $# -ge 4 && "$4" =~ ^[0-9]+$ ]] || die "walk takes a folder, a name, a number of steps and dev flags"
        { validate_dev_flags "${@:5}" && reject_input_flag_without_carrier "" "${@:5}"; } || exit 2 ;;
    log) [[ $# -eq 4 && -f "$4" ]] || die "log takes a folder, a name and an existing run log" ;;
    "") die "nothing asked" ;;
    *) die "unknown word: $1" ;;
esac
command="$1"
[[ "${2:-}" == -* ]] && die "not a folder: $2"
if [[ "$command" != summary && "$command" != claims && ( ! -d "$root/.godot/imported" || -z "$(ls "$root/assets/atlases/baked" 2>/dev/null)" ) ]]; then
    echo "count.sh: this checkout is not imported and baked; run tools/check.sh first" >&2
    exit 2
fi
if [[ "$command" == check ]]; then
    code=0
    said="$(MOMENTS_CHECK=1 timeout 600 "${GODOT:-godot}" --headless --path "$root" \
        res://game/recordings/moments/count.tscn -- --no-save --no-telemetry 2>&1)" || code=$?
    grep -E '^WRONG|moments tried|ERROR|Error' <<<"$said" || code=1
    exit "$code"
fi
mkdir -p "$2"
folder="$(cd "$2" && pwd)"

# One walk: name, steps after which it is quit, a run log to read instead ("" for a run), dev flags.
run_one() {
    local name="$1" steps="$2" from_log="$3" code=0
    shift 3
    local fps=30
    [[ " $* " == *" --recipe "* ]] && fps=60
    MOMENTS_OUT="$folder/$name" MOMENTS_STEPS="$steps" MOMENTS_LOG="$from_log" \
        timeout 3600 "${GODOT:-godot}" --headless --path "$root" --fixed-fps "$fps" --log-file "$folder/$name.godot.log" \
        res://game/recordings/moments/count.tscn -- --no-save --no-telemetry "$@" \
        >"$folder/$name.log" 2>&1 || code=$?
    rm -f "$folder/$name.godot.log"
    # A scene recipe quits with 1 when one of its own checks fails: the walk happened and is counted.
    if [[ $code -eq 1 ]] && grep -q 'SceneRecipe\] unmet observation' "$folder/$name.log"; then
        echo "note: $name failed a check of its own recipe (log: $folder/$name.log)" >&2
        code=0
    fi
    if [[ $code -ne 0 ]] || grep -qE 'SCRIPT ERROR|Parse Error' "$folder/$name.log"; then
        echo "FAILED $name (exit $code, log: $folder/$name.log)" >&2
        return 1
    fi
    echo "walked $name: $(wc -l <"$folder/$name.met.tsv") moments"
}

# One walk of walks.tsv: name, steps, how.
run_listed() {
    local name="$1" steps="$2" how="$3"
    local -a flags
    if [[ "$how" == log ]]; then
        # The scripted run hands in each day's end itself, with no step of a day, so its ends prove nothing.
        grep -vE '^[0-9.]+ (home|lost) ' "$root/tests/fixtures/observed_run_log.txt" >"$folder/$name.txt"
        run_one "$name" 0 "$folder/$name.txt"
        return
    fi
    read -ra flags <<<"$how"
    validate_dev_flags "${flags[@]}" && run_one "$name" "$steps" "" "${flags[@]}"
}

summary() {
    local met=("$folder"/*.met.tsv)
    [[ -e "${met[0]}" ]] || die "no walk in $folder"
    awk -F'\t' '
        FNR == 1 { walk = FILENAME; sub(/.*\//, "", walk); sub(/\.met\.tsv$/, "", walk) }
        FILENAME ~ /\.met\.tsv$/ {
            if (!($1 in by)) { by[$1] = walk; step[$1] = $2; day[$1] = $3; fact[$1] = $4 }
            next
        }
        /^#/ || $0 == "" { next }
        !header { header = 1; print "moment\tmet_by\tstep\tday\tfact"; next }
        { total++; if ($1 in by) { n++; print $1 "\t" by[$1] "\t" step[$1] "\t" day[$1] "\t" fact[$1] }
          else print $1 "\t-\t-\t-\t-" }
        END { printf "%d of %d moments met\n", n, total > "/dev/stderr" }
    ' "${met[@]}" "$list" >"$folder/summary.tsv"
}

# Holds walks.tsv against what FOLDER holds: each moment of the list stands under one walk and no other, a walked one's come on
# it, and one of step 1 before anything touches her, for the baby's before anything but herself feeds the meter.
claims() {
    awk -F'\t' -v folder="$folder" '
        function wrong(says) { print "WRONG " says; bad++ }
        /^#/ || $0 == "" { next }
        FILENAME != reading { reading = FILENAME; split("", at); for (i = 1; i <= NF; i++) at[$i] = i; next }
        FILENAME == ARGV[1] { step_of[$1] = $at["step"]; next }
        {
            walk = $at["walk"]; stands = $at["stands"]; step = $at["step"]
            split("", came); touched = fed = 1e9
            if (stands == "walked") {
                file = folder "/" walk ".met.tsv"
                while ((getline line < file) > 0) { split(line, cell, "\t"); came[cell[1]] = cell[2] }
                close(file)
                file = folder "/" walk ".facts.tsv"
                while ((getline line < file) > 0) {
                    split(line, cell, "\t")
                    if (cell[1] == "her:touched" && cell[2] < touched) touched = cell[2]
                    if (cell[1] == "baby:fed_by_others" && cell[2] < fed) fed = cell[2]
                }
                close(file)
            }
            if ($at["meets"] == "-") next
            n = split($at["meets"], named, " ")
            for (i = 1; i <= n; i++) {
                m = named[i]; held++
                if (!(m in step_of)) wrong(walk " names a moment the list has not: " m)
                if (m in under) wrong(m " stands under " under[m] " and " walk)
                under[m] = walk
                if (step == "-") wrong(walk " is recorded by nobody and is said to meet " m)
                if (stands != "walked") continue
                if (!(m in came)) wrong(walk " does not come to " m)
                else if (step == 1 && step_of[m] == 1 && came[m] >= (m ~ /^baby_/ && fed < touched ? fed : touched))
                    wrong(walk " comes to " m " at step " came[m] ", after she is touched (" touched ") or the meter is fed (" fed ")")
            }
        }
        END {
            for (m in step_of) if (!(m in under)) wrong(m " stands under no walk")
            printf "%d moments held, %d wrong\n", held, bad
            exit bad > 0
        }
    ' "$list" "$walks"
}

case "$command" in
    summary) summary ;;
    claims) claims ;;
    log) run_one "$3" 0 "$(cd "$(dirname "$4")" && pwd)/$(basename "$4")"; summary ;;
    walk) name="$3"; steps="$4"; shift 4; run_one "$name" "$steps" "" "$@"; summary ;;
    all|some)
        failed=0
        while IFS=$'\t' read -r name steps how; do
            [[ "$command" == all || " ${*:3} " == *" $name "* ]] || continue
            run_listed "$name" "$steps" "$how" </dev/null || failed=$((failed + 1))
        done < <(walked)
        summary
        [[ $failed -eq 0 ]] || { echo "$failed walks failed" >&2; exit 1; }
        ;;
esac
