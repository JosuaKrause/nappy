#!/usr/bin/env bash
# Counts which moments of game/recordings/moments.tsv the walks of the old game come to (count.gd).
#
#   game/recordings/moments/count.sh all FOLDER       # everything recorded or authored today, then the summary
#   game/recordings/moments/count.sh walk FOLDER NAME STEPS [dev flags...]   # one walk of your own
#   game/recordings/moments/count.sh log FOLDER NAME RUNLOG                  # one run log, without the game
#   game/recordings/moments/count.sh summary FOLDER   # merge what FOLDER holds
#
# `all` plays every scene recipe in scene-recipes/, the route rig's walk (day 6 of seed 4242), the
# scripted run by its recorded log without the ends it hands in, and three walks of a minute (days 4, 9
# and 13 to the nearest park).
# STEPS is the number of physics steps (30 a second) after which the game is quit; 0 lets it end itself.
# FOLDER gets NAME.met.tsv, NAME.facts.tsv and NAME.log per walk, and summary.tsv: every moment, the walk
# that came to it first, at which step and day, and by which fact. GODOT names the binary, `godot` by
# default. The project has to have been imported. Nothing under user:// is written.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
list="$root/game/recordings/moments.tsv"

usage() { sed -n '2,16s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }
die() { echo "count.sh: $1" >&2; usage >&2; exit 2; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    all|summary) [[ $# -eq 2 ]] || die "$1 takes one folder" ;;
    walk) [[ $# -ge 4 && "$4" =~ ^[0-9]+$ ]] || die "walk takes a folder, a name, a number of steps and dev flags" ;;
    log) [[ $# -eq 4 && -f "$4" ]] || die "log takes a folder, a name and an existing run log" ;;
    "") die "nothing asked" ;;
    *) die "unknown word: $1" ;;
esac
command="$1"
mkdir -p "$2"
folder="$(cd "$2" && pwd)"

# One walk: name, steps after which it is quit, a run log to read instead ("" for a run), dev flags.
run_one() {
    local name="$1" steps="$2" from_log="$3" code=0
    shift 3
    local fps=30
    [[ " $* " == *" --recipe "* ]] && fps=60
    MOMENTS_OUT="$folder/$name" MOMENTS_STEPS="$steps" MOMENTS_LOG="$from_log" \
        timeout 3600 "${GODOT:-godot}" --headless --path "$root" --fixed-fps "$fps" \
        res://game/recordings/moments/count.tscn -- --no-save --no-telemetry "$@" \
        >"$folder/$name.log" 2>&1 || code=$?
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
    all)
        failed=0
        for recipe in "$root"/scene-recipes/*.json; do
            run_one "recipe-$(basename "$recipe" .json)" 5400 "" \
                --recipe "$recipe" --recipe-mode scripted || failed=$((failed + 1))
        done
        run_one rig-walk-day-6 14400 "" --seed 4242 --day 6 --route mark,task,calm,home || failed=$((failed + 1))
        # The scripted run hands in each day's end itself, with no step of a day, so its ends prove nothing.
        grep -vE '^[0-9.]+ (home|lost) ' "$root/tests/fixtures/observed_run_log.txt" >"$folder/scripted-run.txt"
        run_one scripted-run 0 "$folder/scripted-run.txt" || failed=$((failed + 1))
        for day in 4 9 13; do
            run_one "minute-day-$day" 1800 "" --seed 4242 --day "$day" --route calm || failed=$((failed + 1))
        done
        summary
        [[ $failed -eq 0 ]] || { echo "$failed walks failed" >&2; exit 1; }
        ;;
esac
