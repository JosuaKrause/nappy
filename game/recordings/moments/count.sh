#!/usr/bin/env bash
# Counts which moments of game/recordings/moments.tsv the walks of the old game come to (count.gd).
#
#   game/recordings/moments/count.sh all FOLDER       # every walk that walks.tsv says is `walked`, then the summary
#   game/recordings/moments/count.sh some FOLDER NAME...   # those of them that are named
#   game/recordings/moments/count.sh walk FOLDER NAME STEPS [dev flags...]   # one walk of your own
#   game/recordings/moments/count.sh log FOLDER NAME RUNLOG                  # one run log, without the game
#   game/recordings/moments/count.sh summary FOLDER   # merge what FOLDER holds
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

usage() { sed -n '2,17s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }
die() { echo "count.sh: $1" >&2; usage >&2; exit 2; }

# The walks that stand as `walked`, one a line: name, steps, how.
walked() { awk -F'\t' '/^#/ { next } !cols { for (i = 1; i <= NF; i++) at[$i] = i; cols = 1; next }
    $at["stands"] == "walked" { print $at["walk"] "\t" $at["steps"] "\t" $at["how"] }' "$walks"; }

for word in "$@"; do
    [[ "$word" == --help || "$word" == -h ]] && { usage; exit 0; }
done
case "${1:-}" in
    all|summary) [[ $# -eq 2 ]] || die "$1 takes one folder" ;;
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
[[ "$2" == -* ]] && die "not a folder: $2"
if [[ "$command" != summary && ( ! -d "$root/.godot/imported" || -z "$(ls "$root/assets/atlases/baked" 2>/dev/null)" ) ]]; then
    echo "count.sh: this checkout is not imported and baked; run tools/check.sh first" >&2
    exit 2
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

case "$command" in
    summary) summary ;;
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
