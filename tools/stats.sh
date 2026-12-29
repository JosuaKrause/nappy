#!/usr/bin/env bash
# Counts what the run logs say: the days won and lost, what a day was lost to, and the events met most.
#
#   tools/stats.sh nappy-log.txt          # one saved log
#   tools/stats.sh ~/Downloads a.txt      # every .txt and .log of a folder, and one more
#
# A log is the file the game's page saves by its link "Save the log" (docs/TELEMETRY.md, "Where the logs are"). It
# holds every run the browser still kept, each opened by its own first line, so one file is several runs. A run stands
# once in what is counted: the same run saved in two files is told by its first line, which carries the second it
# began in and the build's version, and is counted from the file it stands longest in.
#
# Prints only what a log entry actually carries -- see docs/TELEMETRY.md's entry-kind table.
# A "day" is one `home` or `lost` line; one run can hold several days, so the two counts are not the same thing.
set -uo pipefail

usage() {
    cat <<'EOF'
usage: tools/stats.sh [--help|-h] FILE_OR_FOLDER...

Counts what saved run logs say: the runs, the days won and lost, what a day was lost to, and the events met most.
A log is the file the game's page saves by its link "Save the log"; of a folder, every .txt and .log directly in it
that is one is read. A run that stands in several files is counted once.

  tools/stats.sh nappy-log.txt
  tools/stats.sh ~/Downloads
EOF
}

refuse() { echo "stats: $1" >&2; echo >&2; usage >&2; exit 2; }

for arg in "$@"; do
    case "$arg" in
        --help|-h) usage; exit 0 ;;
        -*) refuse "unknown option: $arg" ;;
    esac
done
[[ $# -gt 0 ]] || refuse "name a saved log, or a folder of them"

# The first line of a run (game/crates/the-run-log).
HEAD='^nappy run log  '

logs=()
for arg in "$@"; do
    if [[ -d "$arg" ]]; then
        for file in "$arg"/*.txt "$arg"/*.log; do
            if [[ -f "$file" ]] && grep -q "$HEAD" "$file"; then logs+=("$file"); fi
        done
    elif [[ ! -f "$arg" ]]; then
        refuse "no such file or folder: $arg"
    elif ! grep -q "$HEAD" "$arg"; then
        echo "stats: no run log in $arg (no line begins with 'nappy run log')" >&2
        exit 1
    else
        logs+=("$arg")
    fi
done
if [[ ${#logs[@]} -eq 0 ]]; then
    echo "stats: no run log in $*" >&2
    exit 1
fi

# Every run once, the longest of those with the same first line.
runs="$(awk -v head="$HEAD" '
    function close_run() {
        if (first != "" && lines[first] < count) { lines[first] = count; text[first] = run }
    }
    FNR == 1 { close_run(); first = ""; run = ""; count = 0 }
    $0 ~ head { close_run(); first = $0; run = ""; count = 0 }
    first != "" { run = run $0 "\n"; count++ }
    END { close_run(); for (one in text) printf "%s", text[one] }
' "${logs[@]}")"

# How many lines are of the kind $1: a line of a log is a time or nothing, its kind, and what is said.
lines_of() { awk -v kind="$1" '$2 == kind { c++ } END { print c + 0 }' <<<"$runs"; }

# What the lines of the kind $1 name first, most first.
named_by() { awk -v kind="$1" '$2 == kind { print $3 }' <<<"$runs" | sort | uniq -c | sort -rn; }

lost="$(lines_of lost)"
echo "runs: $(grep -c "$HEAD" <<<"$runs")"
echo "days: $(lines_of home) won, $lost lost"
if [[ "$lost" -gt 0 ]]; then
    echo "loss causes:"
    named_by lost | while read -r n cause; do printf '  %-24s %d\n' "$cause" "$n"; done
fi
if [[ "$(lines_of near)" -gt 0 ]]; then
    echo "most-met events (near lines, not distinct encounters -- see docs/TELEMETRY.md's near entry):"
    named_by near | head -10 | while read -r n id; do printf '  %-24s %d\n' "$id" "$n"; done
fi
