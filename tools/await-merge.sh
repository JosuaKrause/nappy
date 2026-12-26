#!/usr/bin/env bash
# Waits for auto-merged pull requests to merge: looks every five minutes until an estimate of when their
# CI ends, which it makes anew each time, then every 20 seconds, and exits when every PR is MERGED or one has to be fixed. It only
# reads GitHub (gh pr view/checks, gh api GET), so it needs no identity and
# .claude/hooks/github-write-guard.sh lets it run bare.
#
#   tools/await-merge.sh <pr-number> [<pr-number>...]
#   tools/await-merge.sh --estimate-only <pr-number>...
#   tools/await-merge.sh --max-poll <minutes> <pr-number>...
#   tools/await-merge.sh --verbose <pr-number>...
#
# Where it fits: tools/land-prs.sh turns auto-merge on and stops; this is the check that the merge
# happened (inbox #1070 in gentle-walrus: estimate when CI ends, undershoot a
# little, then poll the rest with a script, not an agent). The orchestrating session runs it
# with the Bash tool's run_in_background, which re-invokes the session when it exits; no agent
# holds the wait.
#
# The estimate (estimate_finish_epoch, one function so it can change in one place): for each
# unfinished job of the PR's latest `ci.yml` run, its start time (now, for a queued one) plus the
# duration the same-named job took in the recent successful `ci.yml` runs on main, the shortest of
# the last three so the estimate undershoots; the latest of those over all jobs, minus one minute.
# The shards take turns, six at once on a pull request, so their share is what is left of them all
# divided by six, or the longest one where that is more. GitHub opens them only once `plan` has ended, so a run that has
# none yet is reckoned with all of main's. A job with no match takes the shortest duration among the run's jobs that do match; no estimate at all means polling from
# now. A batch waits for the latest PR's estimate. **It never gives up on a run that is still going**:
# while one has an unfinished job it goes on, and GitHub ends every job by its own time limit. The
# numbers (three runs, one minute, five minutes, 20 seconds, 30 minutes) are the filer's proposal, not
# the player's.
#
# Nothing starts a pull request's tests but tools/request-ci.sh, which tools/land-prs.sh calls, so
# one whose head shows no run for three minutes (NO_RUN_SECONDS) is reported as never asked for
# instead of being waited on: a commit pushed after the ask is the usual way there, and a label put on
# after it another.
#
# Quiet by default (inbox #1072 in gentle-walrus): the estimate on one line, then one result line
# per PR and main's CI run; --verbose keeps the per-event lines. Every PR is confirmed: one failing PR does not end the script. A PR that cannot merge on its own
# (auto-merge off, or not approved) or was closed is reported at once and not polled. Exits 0 when
# every PR is MERGED (a PR already merged at the start is reported at once), and non-zero, naming
# each failed PR and its reason (a red check, a conflict with main, closed unmerged, auto-merge
# off, not approved, its tests not asked for, or the cap ran out). For each merged PR it prints the prune command
# (for a rollup, the one that closes and retires its parts), and once
# they are done, main's CI run on the last merge commit (or how to find it).
#
# Bash 3.2-safe, like the rest of tools/ -- see tools/lint.sh's own header.
set -uo pipefail

POLL_SECONDS="${AWAIT_MERGE_POLL_SECONDS:-20}"
LOOK_SECONDS=300
HISTORY_RUNS=3
MARGIN_SECONDS=60
DEFAULT_MAX_POLL_MINUTES=30
WORKFLOW_PATH=".github/workflows/ci.yml"
REPO="JosuaKrause/nappy"
VIEW_FIELDS="state,headRefName,url,mergeable,mergeStateStatus,autoMergeRequest,reviewDecision,statusCheckRollup"
# How many shards of a pull request's run go side by side (`max-parallel` in ci.yml).
PR_SHARDS_AT_ONCE=6
# How long a head may show no run before it counts as never asked for: GitHub's list lags the ask.
NO_RUN_SECONDS="${AWAIT_MERGE_NO_RUN_SECONDS:-180}"

# Per-poll and per-event progress lines: printed only with --verbose, so a run that is read costs
# little (inbox #1072 in gentle-walrus). The result lines at the end are always printed.
note() { if [[ "$verbose" -eq 1 ]]; then echo "$@"; fi; }

usage() {
    cat <<'EOF'
usage: tools/await-merge.sh [--help|-h] [--estimate-only] [--verbose] [--max-poll <minutes>] <pr-number> [<pr-number>...]

Waits for pull requests whose auto-merge is on (tools/land-prs.sh) to merge. It computes when their
CI should end (for each unfinished job of the PR's latest ci.yml run, its start plus that job's
shortest duration in the last three successful ci.yml runs on main, the shards six at once; the
latest over all jobs, minus one minute), looks every five minutes until then, reckoning anew each time,
and then every 20 seconds until every PR is MERGED. It goes on for as long as a run has an unfinished
job. A batch waits for the latest PR's estimate. Only reads GitHub.

Quiet by default, so reading its output costs little: one line for the estimate at the start,
then at the end one line per PR (merged with its prune command, or why it failed) and main's CI run
line; nothing per poll. Every PR is confirmed; one failing PR does not end the script. Exits 0 when every PR is MERGED,
printing the tools/prune-merged.sh command for each and then main's CI run on the last merge commit
(the check that PRs touching different files are not wrong together); a PR already merged at the
start is reported at once. A PR with auto-merge off, or not approved, is reported at once and not
polled. Exits non-zero, naming each failed PR and the reason (a red check, a conflict with main,
closed unmerged, auto-merge off, not approved, no tests asked for on its head, the cap ran out).

  --estimate-only     Print each PR's estimate and the time the wait would end, and exit.
  --verbose           Also print every event as it happens (per-poll lines), for debugging.
  --max-poll <min>    How long to go on once no run has an unfinished job: default 30.

  tools/await-merge.sh 1069
  tools/await-merge.sh --estimate-only 1069 1070
EOF
}

estimate_only=0
verbose=0
max_poll_minutes="$DEFAULT_MAX_POLL_MINUTES"
prs=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        --estimate-only) estimate_only=1; shift ;;
        --verbose) verbose=1; shift ;;
        --max-poll)
            if [[ $# -lt 2 || ! "$2" =~ ^[0-9]+$ ]]; then
                echo "--max-poll needs a whole number of minutes" >&2
                echo >&2
                usage >&2
                exit 2
            fi
            max_poll_minutes="$2"
            shift 2
            ;;
        -*)
            echo "unknown argument: $1" >&2
            echo >&2
            usage >&2
            exit 2
            ;;
        *)
            if ! [[ "$1" =~ ^[0-9]+$ ]]; then
                echo "not a PR number: $1" >&2
                echo >&2
                usage >&2
                exit 2
            fi
            prs+=("$1")
            shift
            ;;
    esac
done
if [[ ${#prs[@]} -eq 0 ]]; then
    echo "no PR number given" >&2
    echo >&2
    usage >&2
    exit 2
fi

command -v gh >/dev/null 2>&1 || { echo "gh not found" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "jq not found" >&2; exit 1; }

# shellcheck source=tools/lib_pr_tests.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib_pr_tests.sh"

# The GitHub CLI's own standard error (its error text, and the "hint:" block version 2.107 prints
# after a successful `gh pr view`) goes to this file, never into the JSON it printed on standard
# output.
gh_err="$(mktemp)"
trap 'rm -f "$gh_err"' EXIT

# `gh pr view` of PR $1, its JSON on standard output alone. Fails, saying so, when the CLI fails
# (its own error text shown) or when what it printed is not a JSON object with a state: a failed
# read, never a pull request with an empty review decision.
view_pr() {
    local out
    out="$(gh pr view "$1" --json "$VIEW_FIELDS" 2>"$gh_err")" || {
        echo "gh pr view $1 failed: $(cat "$gh_err")" >&2
        return 1
    }
    if ! jq -e '.state | strings' >/dev/null 2>&1 <<<"$out"; then
        echo "gh pr view $1 failed: its output is not JSON with a state: $out" >&2
        return 1
    fi
    printf '%s\n' "$out"
}

# The shortest duration in seconds of each job name over the last HISTORY_RUNS successful ci.yml
# runs on main, as a JSON object {name: seconds}; {} when none can be read.
history_durations() {
    local runs ids id jobs all="[]"
    runs="$(gh api "repos/$REPO/actions/runs?branch=main&status=success&per_page=20" 2>/dev/null)" || { echo '{}'; return; }
    ids="$(jq -r --arg p "$WORKFLOW_PATH" --argjson n "$HISTORY_RUNS" \
        '[.workflow_runs[] | select(.path == $p)][:$n][] | .id' <<<"$runs")"
    for id in $ids; do
        jobs="$(gh api "repos/$REPO/actions/runs/$id/jobs?per_page=100" 2>/dev/null)" || continue
        all="$(jq -c --argjson j "$jobs" '. + [$j.jobs[]
            | select(.conclusion == "success" and .started_at != null and .completed_at != null)
            | {name, s: ((.completed_at | fromdateiso8601) - (.started_at | fromdateiso8601))}]' <<<"$all")"
    done
    jq -c 'group_by(.name) | map({key: .[0].name, value: (map(.s) | min)}) | from_entries' <<<"$all"
}

# The epoch second PR $1's CI should end, minus the margin; nothing when it cannot be told.
# $2 is the history_durations object, $3 the current epoch.
estimate_finish_epoch() {
    local n="$1" history="$2" now="$3" sha runs run_id jobs
    sha="$(gh pr view "$n" --json headRefOid -q .headRefOid 2>/dev/null)" || return 0
    [[ -n "$sha" ]] || return 0
    runs="$(gh api "repos/$REPO/actions/runs?head_sha=$sha&per_page=30" 2>/dev/null)" || return 0
    run_id="$(jq -r --arg p "$WORKFLOW_PATH" '[.workflow_runs[] | select(.path == $p)][0].id // empty' <<<"$runs")"
    [[ -n "$run_id" ]] || return 0
    jobs="$(gh api "repos/$REPO/actions/runs/$run_id/jobs?per_page=100" 2>/dev/null)" || return 0
    jq -r --argjson h "$history" --argjson now "$now" --argjson margin "$MARGIN_SECONDS" \
        --argjson atonce "$PR_SHARDS_AT_ONCE" '
        ([.jobs[] | $h[.name] | select(. != null)] | min) as $fallback
        | (if any(.jobs[]; .name == "no tests asked for") then [] else .jobs end) as $jobs
        | (if ($jobs | length) == 0 or any($jobs[]; (.name | startswith("shards")) or .name == "test") then []
           else [$h | keys[] | select(startswith("shards (")) | {name: ., status: "queued"}] end) as $unopened
        | [($jobs + $unopened)[] | select(.status != "completed")
            | ((if .status == "in_progress" and .started_at != null
                then (.started_at | fromdateiso8601) else $now end) as $start
              | ($h[.name] // $fallback) as $dur
              | if $dur == null then empty
                else {shard: (.name | startswith("shards (")), end: ($start + $dur)} end)]
        | ([.[] | select(.shard) | [.end - $now, 0] | max]
            | if length == 0 then []
              else [$now + ([max, (add / $atonce | floor)] | max)] end) as $shards
        | ([.[] | select(.shard | not) | .end] + $shards)
        | if length == 0 then empty else (max - $margin) end' <<<"$jobs"
}

iso() { jq -rn --argjson e "$1" '$e | todate'; }

# Failing or cancelled checks of PR $1, of each workflow's newest run, one name per line.
red_checks() {
    local checks
    checks="$(gh pr checks "$1" --json name,bucket,link,workflow 2>/dev/null)"
    [[ -n "$checks" ]] || return 0
    pr_red_checks "$checks" | sed 's/  [^ ]*$//'
}

# Why PR $1 cannot merge on its own, from its `gh pr view` JSON $2; nothing when it can.
cannot_merge_reason() {
    local info="$2"
    if [[ "$(jq -r '.autoMergeRequest == null' <<<"$info")" == true ]]; then
        echo "auto-merge is off (turn it on with tools/land-prs.sh $1)"
    elif [[ "$(jq -r '.reviewDecision // ""' <<<"$info")" != APPROVED ]]; then
        echo "not approved (review decision: $(jq -r '.reviewDecision // "none"' <<<"$info")); it waits for a person, not for CI"
    fi
}

est_line() { if [[ "$verbose" -eq 1 || "$estimate_only" -eq 1 ]]; then echo "$@"; fi; }

now="$(date +%s)"
pending=()
branches=()
merged=()
merged_branches=()
failures=()
history="$(history_durations)"
latest=""
cap="$((max_poll_minutes * 60))"
for n in "${prs[@]}"; do
    info="$(view_pr "$n")" || exit 1
    state="$(jq -r .state <<<"$info")"
    branch="$(jq -r .headRefName <<<"$info")"
    if [[ "$state" == MERGED ]]; then
        note "PR #$n is already merged: tools/prune-merged.sh $branch"
        merged+=("$n")
        merged_branches+=("$branch")
        continue
    fi
    if [[ "$state" == CLOSED ]]; then
        note "PR #$n was closed without merging: $(jq -r .url <<<"$info")" >&2
        failures+=("#$n closed without merging")
        continue
    fi
    reason="$(cannot_merge_reason "$n" "$info")"
    if [[ -n "$reason" ]]; then
        note "PR #$n cannot merge on its own: $reason ($(jq -r .url <<<"$info"))" >&2
        failures+=("#$n $reason")
        continue
    fi
    est="$(estimate_finish_epoch "$n" "$history" "$now")"
    if [[ -n "$est" ]]; then
        est_line "PR #$n: CI should end about $(iso "$((est + MARGIN_SECONDS))"); estimate $(iso "$est")"
        if [[ -z "$latest" || "$est" -gt "$latest" ]]; then latest="$est"; fi
    else
        est_line "PR #$n: no estimate; polling from now"
    fi
    pending+=("$n")
    branches+=("$branch")
done

# main's CI run on the last merge commit among the merged PRs: the check that PRs which touch
# different files are not wrong together, since each one's own CI ran before the others merged.
report_main_run() {
    [[ ${#merged[@]} -gt 0 ]] || return 0
    local n sha at best_at="" best_sha="" run_url
    for n in "${merged[@]}"; do
        sha="$(gh pr view "$n" --json mergeCommit -q '.mergeCommit.oid // empty' 2>/dev/null)"
        at="$(gh pr view "$n" --json mergedAt -q '.mergedAt // empty' 2>/dev/null)"
        if [[ -n "$sha" && ( -z "$best_at" || "$at" > "$best_at" ) ]]; then best_at="$at"; best_sha="$sha"; fi
    done
    [[ -n "$best_sha" ]] || return 0
    run_url="$(gh api "repos/$REPO/actions/runs?head_sha=$best_sha" \
        -q "[.workflow_runs[] | select(.path == \"$WORKFLOW_PATH\")][0].html_url // empty" 2>/dev/null)"
    if [[ -n "$run_url" ]]; then
        echo "main's CI run on the last merge commit ${best_sha:0:9}, the check that these PRs are not wrong together: $run_url"
    else
        echo "main's CI run on the last merge commit ${best_sha:0:9} has not started yet; find it with:" \
            "gh run list --branch main --limit 3"
    fi
}

finish() {
    local i
    for ((i = 0; i < ${#merged[@]}; i++)); do
        case "${merged_branches[$i]}" in
            rollup-*) echo "merged #${merged[$i]}, a rollup: uv run python tools/rollup.py finish --role <its role> ${merged[$i]}" ;;
            *) echo "merged #${merged[$i]}: tools/prune-merged.sh ${merged_branches[$i]}" ;;
        esac
    done
    for ((i = 0; i < ${#failures[@]}; i++)); do echo "failed ${failures[$i]}"; done
    report_main_run
    if [[ ${#failures[@]} -eq 0 ]]; then
        exit 0
    fi
    exit 1
}

if [[ ${#pending[@]} -eq 0 ]]; then
    finish
fi

if [[ -n "$latest" && "$latest" -gt "$now" ]]; then
    wait_until="$latest"
else
    wait_until="$now"
fi
deadline="$((wait_until + cap))"
echo "wait: CI should end about $(iso "$wait_until") ($((wait_until - now)) s from now); a look every ${LOOK_SECONDS} s until then, every ${POLL_SECONDS} s after, and an end $((cap / 60)) min after no run has an unfinished job"
if [[ "$estimate_only" -eq 1 ]]; then
    exit 0
fi

next_look="$((now + LOOK_SECONDS))"
going=0
while true; do
    still=()
    still_branches=()
    i=0
    for n in "${pending[@]}"; do
        branch="${branches[$i]}"
        i=$((i + 1))
        info="$(view_pr "$n" 2>/dev/null)" || {
            still+=("$n"); still_branches+=("$branch"); continue
        }
        state="$(jq -r .state <<<"$info")"
        url="$(jq -r .url <<<"$info")"
        if [[ "$state" == MERGED ]]; then
            note "PR #$n merged: tools/prune-merged.sh $branch"
            merged+=("$n")
            merged_branches+=("$branch")
            continue
        fi
        if [[ "$state" == CLOSED ]]; then
            note "PR #$n was closed without merging: $url" >&2
            failures+=("#$n closed without merging")
            continue
        fi
        if [[ "$(jq -r .mergeable <<<"$info")" == CONFLICTING || "$(jq -r .mergeStateStatus <<<"$info")" == DIRTY ]]; then
            note "PR #$n conflicts with main: resolve it with tools/update-pr.sh $n ($url)" >&2
            failures+=("#$n conflicts with main")
            continue
        fi
        failing="$(red_checks "$n")"
        if [[ -n "$failing" ]]; then
            note "PR #$n has a red check: $(tr '\n' ' ' <<<"$failing")($url)" >&2
            failures+=("#$n red check: $(tr '\n' ' ' <<<"$failing")")
            continue
        fi
        reason="$(cannot_merge_reason "$n" "$info")"
        if [[ -n "$reason" ]]; then
            note "PR #$n cannot merge on its own: $reason ($url)" >&2
            failures+=("#$n $reason")
            continue
        fi
        if [[ "$(($(date +%s) - now))" -ge "$NO_RUN_SECONDS" ]]; then
            case "$(pr_tests_state "$info")" in
                none) reason="its tests were not asked for on its head (tools/land-prs.sh $n)" ;;
                replaced) reason="a label put on since took the place of the run asked for: ask again (tools/land-prs.sh $n)" ;;
            esac
            if [[ -n "$reason" ]]; then
                note "PR #$n: $reason ($url)" >&2
                failures+=("#$n $reason")
                continue
            fi
        fi
        still+=("$n"); still_branches+=("$branch")
    done
    pending=(${still[@]+"${still[@]}"})
    branches=(${still_branches[@]+"${still_branches[@]}"})
    if [[ ${#pending[@]} -eq 0 ]]; then
        finish
    fi
    # Reckoned anew every five minutes, and before giving up: the shards open late and a machine may be long
    # in coming. While a run has an unfinished job there is an estimate, and nothing is given up.
    at="$(date +%s)"
    if [[ "$at" -ge "$next_look" || "$at" -ge "$deadline" ]]; then
        next_look="$((at + LOOK_SECONDS))"
        going=0
        for n in "${pending[@]}"; do
            est="$(estimate_finish_epoch "$n" "$history" "$at")"
            [[ -n "$est" ]] || continue
            if [[ "$going" -eq 0 || "$est" -gt "$wait_until" ]]; then wait_until="$est"; fi
            going=1
        done
        if [[ "$going" -eq 1 ]]; then deadline="$(((wait_until > at ? wait_until : at) + cap))"; fi
    fi
    if [[ "$going" -eq 0 && "$at" -ge "$deadline" ]]; then
        for n in "${pending[@]}"; do
            note "PR #$n still not merged after the cap (${max_poll_minutes} min without an unfinished job)" >&2
            failures+=("#$n not merged within the cap")
        done
        finish
    fi
    nap="$((wait_until - at))"
    if [[ "$nap" -gt "$LOOK_SECONDS" ]]; then nap="$LOOK_SECONDS"; fi
    if [[ "$nap" -lt "$POLL_SECONDS" ]]; then nap="$POLL_SECONDS"; fi
    sleep "$nap"
done
