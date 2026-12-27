#!/usr/bin/env bash
# Records the old game's dawns (the city, the ground at three moments, the lesson walk, the routes, the houses' doors
# and windows, the region's walls, the fire streets, the closures, the walls that can fall and that did, the day's plan,
# its units' draws, what lies on the streets and the run) as files in the forms of the crate `facts`.
#
#   game/recordings/dawn/record.sh small             # the small set, checked in beside the tests of `facts`
#   game/recordings/dawn/record.sh large <folder>    # the large set into a folder outside the repository
#
# The small set is recorded twice. The large one takes hours and is recorded once, and then ten of its dawns again.
# What is recorded twice has to be the same files with the same bytes, or no set is written. `small` writes
# game/crates/facts/tests/old_game/dawns/; `large` writes <folder>, which has to be empty or not there, and
# large.sha256 beside this script: a line for each city no run is played on, and one for each run, the checksum of the
# checksums of its files (<folder>/files.sha256 has them one by one). The sheets have to be baked and the project
# imported (tools/check.sh does both). Godot is started twice, without a window; GODOT names it, `godot` by default.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../../.." && pwd)"

usage() { sed -n '2,14s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
esac
set_name="${1:-}"
case "$set_name" in
    small) [[ $# -eq 1 ]] || { usage >&2; exit 2; }; folder="$root/game/crates/facts/tests/old_game/dawns" ;;
    large) [[ $# -eq 2 ]] || { usage >&2; exit 2; }; folder="$2" ;;
    *) usage >&2; exit 2 ;;
esac
if [[ "$set_name" == "large" && -d "$folder" && -n "$(ls -A "$folder")" ]]; then
    echo "record.sh: $folder is not empty" >&2
    exit 2
fi

# A tree's ground follows from its picture's size, so a city made on unbaked or stale sheets is wrong without a word.
if ! "$root/tools/bake-atlases.sh" --check >/dev/null; then
    echo "record.sh: the sheets are not baked from this tree: run tools/check.sh first" >&2
    exit 1
fi

scratch="$(mktemp -d "${TMPDIR:-/tmp}/record-dawn.XXXXXX")"
trap 'rm -rf "$scratch"' EXIT

# Records the set $2 into $1, failing on any error the engine prints, since it goes on after one.
record() {
    local into="$1" log="$scratch/godot.log"
    mkdir -p "$into"
    if ! "${GODOT:-godot}" --headless --path "$root" --script res://game/recordings/dawn/record.gd -- \
            "$2" "$into" --no-save >"$log" 2>&1 || grep -qE '^(SCRIPT )?ERROR' "$log"; then
        # `head` closing the pipe early fails the line under `pipefail`, which must not end the script here.
        grep -E -A4 'ERROR|FAULT' "$log" | head -60 >&2 || true
        echo "record.sh: the recording failed" >&2
        exit 1
    fi
}

started=$SECONDS
record "$scratch/first" "$set_name"
same=1
if [[ "$set_name" == "small" ]]; then
    record "$scratch/again" small
    diff -rq "$scratch/first" "$scratch/again" || same=0
    compared="twice the same"
else
    record "$scratch/again" again
    # The lists count the whole of a set, so the dawns' own files alone are held to each other: every file the first
    # recording has of those dawns and of their runs against every file of the second, by name, and then by bytes.
    dawns="$(cd "$scratch/again" && printf '%s\n' *.json | sed -nE 's/^[a-z-]+-([0-9]+-[0-9]+)\.json$/\1/p' | sort -u)"
    if [[ "$(wc -l <<<"$dawns")" -ne 10 ]]; then
        echo "record.sh: the second recording does not have ten dawns" >&2
        same=0
    fi
    of_dawns="-($(paste -sd'|' <<<"$dawns"))\.json\$"
    of_runs="^(city|tags)-($(cut -d- -f1 <<<"$dawns" | sort -u | paste -sd'|'))\.json\$"
    diff <(cd "$scratch/first" && printf '%s\n' *.json | grep -E -e "$of_dawns|$of_runs") \
        <(cd "$scratch/again" && printf '%s\n' *.json) || same=0
    count=0
    for file in "$scratch/again"/*.json; do
        cmp "$file" "$scratch/first/$(basename "$file")" || same=0
        count=$((count + 1))
    done
    compared="$count files of ten dawns the same again"
fi
if [[ $same -eq 0 ]]; then
    trap - EXIT
    echo "record.sh: two recordings of the same dawn differ; both are kept in $scratch" >&2
    exit 1
fi

mkdir -p "$folder"
rm -f "$folder"/*.json "$folder"/*.list "$folder"/files.sha256
cp "$scratch/first"/* "$folder"/

if [[ "$set_name" == "large" ]]; then
    (cd "$folder" && LC_ALL=C sha256sum -- *.json *.list >files.sha256)
    (
        cd "$folder"
        export LC_ALL=C
        while read -r seed _; do
            if [[ -e "run-$seed-1.json" ]]; then
                printf '%s  run-%s\n' "$(sha256sum -- "city-$seed.json" "tags-$seed.json" ./*-"$seed"-*.json | sha256sum | cut -c1-64)" "$seed"
            else
                sha256sum -- "city-$seed.json"
            fi
        done <cities.list
        sha256sum -- cities.list came.list
    ) >"$here/large.sha256"
fi

echo "came: $(tr '\n' ';' <"$folder/came.list")"
echo "record.sh: $set_name, $(find "$folder" -type f | wc -l) files, $(du -sh "$folder" | cut -f1)," \
    "$compared, $(((SECONDS - started + 30) / 60)) minutes"
