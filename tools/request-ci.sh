#!/usr/bin/env bash
# Asks GitHub to run a pull request's tests: the full run of .github/workflows/ci.yml on the merge
# result, which nothing else starts. A push to a branch starts none and neither does opening a pull
# request; one is asked for when the pull request is ready to be merged, as the last look for
# something missed. tools/land-prs.sh calls this for every pull request it lands, so this is run by
# hand only to have the tests without landing, or to have them again.
#
#   tools/request-ci.sh <pr-number> [<pr-number>...]
#   tools/request-ci.sh --again <pr-number>...
#   tools/request-ci.sh --dry-run <pr-number>...
#
# It asks by putting the label `run-tests` on the pull request, which is the event the workflow
# starts on, and takes the label off again at once: the event is what counts, a label left on would
# say "asked for" of every later commit, and putting on a label that is already there starts nothing.
# It then waits until the run exists, up to START_WAIT_SECONDS, since GitHub starts none, and says
# nothing, for a pull request that conflicts with main.
#
# Any pull request into main will do, one that rolls several up into one included: it asks for the run
# of the number it is given and never merges. One into another branch is refused, since a `test` earned
# there would still stand on the commit once the base is changed to main, and ci.yml starts none for it.
#
# Every GitHub call goes through the caller's own agent identity (tools/lib_agent_role.sh), so run it
# through `uv run python tools/agent-identity.py run <role> -- tools/request-ci.sh ...`.
#
# Bash 3.2-safe, like the rest of tools/ -- see tools/lint.sh's own header.
set -uo pipefail

LABEL="run-tests"
REPO="JosuaKrause/nappy"
START_WAIT_SECONDS="${REQUEST_CI_START_WAIT_SECONDS:-120}"
START_POLL_SECONDS="${REQUEST_CI_START_POLL_SECONDS:-5}"

usage() {
    cat <<'USAGE'
usage: tools/request-ci.sh [--help|-h] [--dry-run] [--again] <pr-number> [<pr-number>...]

Asks GitHub to run the full tests of each pull request, on its merge with main, and prints the run.
Nothing else starts one: not a push, not opening the pull request. tools/land-prs.sh asks by itself,
so this is for having the tests without landing. It never merges.

A pull request whose head has a green `test` or a run under way is left alone, unless another label put
on since took that run's place, which GitHub then reads instead. One whose `test` is red is refused,
since the same commit gives the same answer; --again asks all the same. A closed pull request, a draft,
one into another branch than main and one that conflicts with main are refused. Exits 0 when every pull request
has a run or a green `test`, and 1 otherwise, naming each that has not.

  --again             Ask even where the head has a green or a red `test` or a run under way (which
                      the new one cancels): after a failure that was the machine's, or a changed
                      label a check reads.
  --dry-run           Say what would be asked for; writes nothing.

  tools/request-ci.sh 2893
  tools/request-ci.sh --again 2893
USAGE
}

dry_run=0
again=0
prs=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        --dry-run) dry_run=1; shift ;;
        --again) again=1; shift ;;
        *)
            if ! [[ "$1" =~ ^[0-9]+$ ]]; then
                if [[ "$1" == -* ]]; then echo "unknown argument: $1" >&2; else echo "not a PR number: $1" >&2; fi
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

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1
command -v gh >/dev/null 2>&1 || { echo "gh not found" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "jq not found" >&2; exit 1; }

# shellcheck source=tools/lib_agent_role.sh
source "$root/tools/lib_agent_role.sh"
# shellcheck source=tools/lib_pr_tests.sh
source "$root/tools/lib_pr_tests.sh"

# The GitHub CLI's own standard error, kept out of the JSON it prints on standard output.
gh_err="$(mktemp)"
trap 'rm -f "$gh_err"' EXIT

# The newest run of ci.yml on commit $1 whose tests were asked for (its title says so, `run-name` in
# ci.yml) as "<id> <url>", or "0" when there is none.
# Fails when GitHub cannot be read.
newest_run() {
    local line
    line="$(agent_run gh api \
        "repos/$REPO/actions/workflows/ci.yml/runs?head_sha=$1&event=pull_request&per_page=30" \
        --jq '([.workflow_runs[] | select(.display_title | startswith("Tests asked for"))][0] // empty) | "\(.id) \(.html_url)"' 2>"$gh_err")" || return 1
    echo "${line:-0}"
}

# Asks for the run of pull request $1, whose head is $2, and prints it once it exists.
ask() {
    local n="$1" sha="$2" before after waited=0
    before="$(newest_run "$sha")" || { echo "PR #$n: could not list its runs: $(cat "$gh_err")" >&2; return 1; }
    # A label left on by hand: putting it on again would start nothing.
    agent_run gh pr edit "$n" --remove-label "$LABEL" >/dev/null 2>&1 || true
    if ! agent_run gh pr edit "$n" --add-label "$LABEL" >/dev/null 2>"$gh_err"; then
        echo "PR #$n: could not put the label $LABEL on: $(cat "$gh_err")" >&2
        return 1
    fi
    agent_run gh pr edit "$n" --remove-label "$LABEL" >/dev/null 2>"$gh_err" \
        || echo "PR #$n: the label $LABEL could not be taken off again (harmless): $(cat "$gh_err")" >&2
    while :; do
        after="$(newest_run "$sha")" || after=0
        if [[ "${after%% *}" -gt "${before%% *}" ]]; then
            echo "PR #$n: its tests are asked for on ${sha:0:9}: ${after#* }"
            return 0
        fi
        if [[ "$waited" -ge "$START_WAIT_SECONDS" ]]; then
            echo "PR #$n: asked, but no run started on ${sha:0:9} within ${START_WAIT_SECONDS} s." \
                "GitHub starts none for a pull request that conflicts with main (tools/update-pr.sh $n)." >&2
            return 1
        fi
        sleep "$START_POLL_SECONDS"
        waited=$((waited + START_POLL_SECONDS))
    done
}

failed=0
for n in "${prs[@]}"; do
    if ! info="$(agent_run gh pr view "$n" --json state,isDraft,mergeable,headRefOid,baseRefName,statusCheckRollup 2>"$gh_err")" \
            || ! jq -e '.headRefOid | strings' >/dev/null 2>&1 <<<"$info"; then
        echo "PR #$n: could not be read: $(cat "$gh_err")" >&2
        failed=1
        continue
    fi
    sha="$(jq -r .headRefOid <<<"$info")"
    reason=""
    if [[ "$(jq -r .state <<<"$info")" != OPEN ]]; then
        reason="it is not open"
    elif [[ "$(jq -r .isDraft <<<"$info")" == true ]]; then
        reason="it is a draft, and the tests are for a pull request that is ready to be merged"
    elif [[ "$(jq -r .baseRefName <<<"$info")" != main ]]; then
        reason="it goes into $(jq -r .baseRefName <<<"$info") and not into main, and only what goes into main is tested at GitHub"
    elif [[ "$(jq -r .mergeable <<<"$info")" == CONFLICTING ]]; then
        reason="it conflicts with main, where GitHub starts no run: resolve it with tools/update-pr.sh $n"
    fi
    if [[ -n "$reason" ]]; then
        echo "PR #$n: no tests asked for: $reason" >&2
        failed=1
        continue
    fi
    tests="$(pr_tests_state "$info")"
    if [[ "$again" -eq 0 ]]; then
        case "$tests" in
            green) echo "PR #$n: the test check is green on ${sha:0:9} already, nothing asked for"; continue ;;
            running) echo "PR #$n: a run is under way on ${sha:0:9} already, nothing asked for"; continue ;;
            red)
                echo "PR #$n: the test check is red on ${sha:0:9}: fix it, or ask again with --again if the failure was the machine's" >&2
                failed=1
                continue ;;
        esac
    fi
    if [[ "$dry_run" -eq 1 ]]; then
        echo "PR #$n: would ask for its tests on ${sha:0:9} (now: $tests)"
        continue
    fi
    ask "$n" "$sha" || failed=1
done
exit "$failed"
