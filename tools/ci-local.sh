#!/usr/bin/env bash
# Runs on this machine what .github/workflows/ci.yml runs at GitHub, and says at the end what it did
# not run. A pull request's tests at GitHub start only once it is ready to be merged
# (tools/request-ci.sh), so this is how a builder finds out before that.
#
#   tools/ci-local.sh                         everything
#   tools/ci-local.sh --only gates,hooks      two parts
#
# The parts are CI's jobs by name: gates, hooks, rust, page, cost-table. `step` below
# names each step once, and tools/test_ci_workflow.py fails when a step of ci.yml has none here.
#
# The order: a lane for each part but the page, side by side; Cargo lets one of those that build do so at a
# time, since they share a folder. Then the page by itself: what it waits for in the browser is time.
#
# Bash 3.2-safe, like the rest of tools/ -- see tools/lint.sh's own header.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PARTS="gates hooks rust page cost-table"

usage() {
    cat <<'USAGE'
usage: tools/ci-local.sh [--help|-h] [--only PART[,PART...]] [--pr N] [--browser PATH] [--list]

Runs what CI runs, on this machine and on the tree as it stands, goes on after a failure, and ends
with what passed, what failed (with its log) and what it did not run. Exits 0 only when everything
it ran passed; a part it could not run is named and does not fail it.

  --only PARTS      Only these: gates, hooks, rust, page, cost-table (CI's job names).
  --pr N            The pull request whose description the gates read; without it, the
                    branch's own open one, and with none those checks are named as not run.
  --browser PATH    A Chrome for the page part; without it google-chrome or chromium on PATH, and with
                    none the part is named as not run.
  --list            Print the steps and run nothing.

A branch skips what CI does, unless --only names it: rust where its committed changes are documents alone, and the
page where it is built from and tried by none of them.

  tools/ci-local.sh
  tools/ci-local.sh --only gates,hooks,cost-table
USAGE
}

bad() { echo "$1" >&2; echo >&2; usage >&2; exit 2; }

only=""
pr=""
browser=""
list=0
while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        --list) list=1; shift ;;
        --pr)
            [[ $# -ge 2 && "$2" =~ ^[1-9][0-9]*$ ]] || bad "--pr needs a pull request's number"
            pr="$2"
            shift 2 ;;
        --only)
            [[ $# -ge 2 && -n "$2" ]] || bad "--only needs a list of parts"
            only="$(tr ',' ' ' <<<"$2")"
            for part in $only; do
                [[ " $PARTS " == *" $part "* ]] || bad "unknown part: $part"
            done
            shift 2 ;;
        --browser)
            [[ $# -ge 2 && -x "$2" ]] || bad "--browser needs a program that can be run"
            browser="$2"
            shift 2 ;;
        *) bad "unknown argument: $1" ;;
    esac
done

cd "$root" || exit 1
command -v uv >/dev/null 2>&1 || { echo "uv is not on PATH; see .claude/skills/python-tooling/SKILL.md" >&2; exit 1; }

work="$(mktemp -d "${TMPDIR:-/tmp}/nappy-ci-local.XXXXXX")" || exit 1
results="$work/results"
skipped="$work/skipped"
: > "$results"
: > "$skipped"
started="$(date +%s)"

# Everything a process started, then the process: a signal to a shell alone leaves its child running.
kill_tree() {
    local child
    for child in $(pgrep -P "$1" 2>/dev/null); do kill_tree "$child"; done
    kill -TERM "$1" 2>/dev/null
}
stop_all() {
    local child
    trap - INT TERM
    for child in $(jobs -pr); do kill_tree "$child"; done
    wait
    echo "stopped; the logs so far are in $work" >&2
    exit 130
}
trap stop_all INT TERM

wanted() { [[ -z "$only" || " $only " == *" $1 "* ]]; }
not_run() { printf '%s\t%s\n' "$1" "$2" >> "$skipped"; }

# Runs a command with the interrupt signal as a terminal's own command has it. A shell starts what it
# puts in the background with that signal ignored, and a check that interrupts what it started
# (tools/test_cli_help.sh) would wait for ever.
with_interrupts() {
    python3 -c 'import os, signal, sys
signal.signal(signal.SIGINT, signal.SIG_DFL)
signal.signal(signal.SIGQUIT, signal.SIG_DFL)
os.execvp(sys.argv[1], sys.argv[1:])' "$@"
}

# Runs one step: its part, its name, then its command. The output goes to a log of its own, one line
# goes to the screen when it ends, and a line to the results.
step() {
    local part="$1" name="$2" log at status word
    shift 2
    if [[ "$list" -eq 1 ]]; then echo "$part: $*"; return 0; fi
    log="$work/$(tr -c 'a-zA-Z0-9\n' '-' <<<"$part-$name").log"
    at="$(date +%s)"
    # In the background and waited for: a trap runs during a `wait`, and not before a command in the
    # foreground has ended, which would leave a stop unheard for as long as the step takes.
    with_interrupts "$@" > "$log" 2>&1 &
    wait "$!"
    status=$?
    word=ok
    [[ "$status" -eq 0 ]] || word=FAILED
    printf '%s\t%s\t%s\t%s\t%s\n' "$word" "$part" "$name" "$(($(date +%s) - at))" "$log" >> "$results"
    printf '%-6s %-10s %s (%s s)\n' "$word" "$part" "$name" "$(($(date +%s) - at))"
    return "$status"
}

flags=""
if [[ "$list" -eq 0 ]]; then
    git fetch --quiet origin main 2>/dev/null || echo "note: could not fetch origin/main; the base is the copy here" >&2
    flags="$(uv run python tools/ci_classify.py --base origin/main)" || exit 1
fi
is() { grep -qE "^$1=true" <<<"$flags"; }
dirty="$(git status --porcelain | head -n 1)"
docs_only=0
skips_new_page=0
if is docs_only && [[ -z "$dirty" ]]; then docs_only=1; fi
if is skips_new_page && [[ -z "$dirty" ]]; then skips_new_page=1; fi
[[ -n "$pr" || "$list" -eq 1 ]] || pr="$(gh pr view --json number,state -q 'select(.state == "OPEN") | .number' 2>/dev/null)" || pr=""

gates() {
    step gates "the docs' lint" ./tools/lint.sh
    step gates "help and refusals of every shell tool" ./tools/test_cli_help.sh
    step gates "a fresh token per GitHub write" ./tools/test_lib_agent_role.sh
    step gates "the platform layer" ./tools/test_lib_platform.sh
    step gates "the agent setup" ./tools/test_agent_setup.sh
    step gates "the machine setup" ./tools/test_machine_setup.sh
    step gates "the merge tools read JSON" ./tools/test_gh_json_stderr.sh
    step gates "the agent survey" ./tools/test_agent_status.sh
    step gates "the Python tools" ./tools/pycheck.sh
    step gates "the trial's built pages" python3 trials/rust-and-typescript/check_built.py
    step gates "items of game/ only tests name" uv run python tools/lib_game_members.py --base origin/main
    step gates "the telemetry kinds" uv run python tools/ci_telemetry_kinds.py
    step gates "the README of the recorded walks" uv run python tools/ci_steps_readme.py
    step gates "no handoff file" uv run python tools/ci_no_handoff.py --base origin/main
    if [[ -z "$pr" && "$list" -eq 0 ]]; then
        not_run "gates: what the description says" "the branch has no open pull request yet"
        return 0
    fi
    if is queue_only || [[ "$list" -eq 1 ]]; then
        step gates "the queue update" uv run python tools/ci_queue_update.py --base origin/main --pr "$pr"
    fi
    step gates "the notes it files" uv run python tools/ci_transcription.py --base origin/main --pr "$pr"
    if is touches_code || [[ "$list" -eq 1 ]]; then
        step gates "its queue item and record" uv run python tools/ci_code_pr_queue.py --base origin/main --pr "$pr"
    fi
    step gates "a deleted model's item" uv run python tools/ci_model_items.py --base origin/main --pr "$pr"
    step gates "the architecture questions" uv run python tools/ci_pr_questions.py --base origin/main --pr "$pr"
}
hooks() {
    step hooks "the hooks that name the rules" ./tools/test_rules_hooks.sh
}

rust() {
    if [[ "$docs_only" -eq 1 && -z "$only" ]]; then
        not_run rust "the branch changes documents alone, and CI skips the game's tests too"
        return 0
    fi
    step rust "the game" ./tools/game.sh check
    step rust "what its check has to catch" ./tools/test_game.sh
    step rust "the bake" ./tools/bake-atlases.sh --test
    step rust "that bake and the check of it" ./tools/bake-atlases.sh
    step rust "that bake and the check of it" ./tools/bake-atlases.sh --check
}

cost_table() {
    step cost-table "the cost table" ./tools/cost-table.sh --check
}

# Sets `chrome` to a Chrome this machine can run the page in, and says why it has none.
find_chrome() {
    local node_major
    chrome="$browser"
    [[ -n "$chrome" ]] || chrome="$(command -v google-chrome || command -v chromium || command -v chromium-browser || true)"
    node_major="$(node --version 2>/dev/null | sed 's/^v\([0-9]*\).*/\1/')"
    [[ "$list" -eq 0 ]] || return 0
    if [[ -z "$chrome" ]]; then not_run page "no Chrome on this machine (--browser PATH)"; return 1; fi
    if [[ "${node_major:-0}" -lt 22 ]]; then not_run page "it needs Node 22 or newer"; return 1; fi
}

page_part() {
    local chrome
    if [[ "$skips_new_page" -eq 1 && -z "$only" ]]; then
        not_run page "the branch changes nothing the game's page is built from or tried by, and CI skips it too"
        return 0
    fi
    find_chrome || return 0
    # As the candidate, which is what CI's job and the deploy of main build.
    if step page "the game's page" env NAPPY_CHANNEL=rc ./tools/game.sh page; then
        step page "the game's page played in Chrome" node game/crates/the-game/page/try.mjs \
            --browser "$chrome" --pictures "$work/new-page-result"
        mkdir -p "$work/new-page-result/kept"
        step page "the game's page closed and opened again" node game/crates/the-game/page/kept.mjs \
            --browser "$chrome" --pictures "$work/new-page-result/kept"
    fi
    step page "the shell's try-out page" ./tools/game.sh page one_box || return 0
    step page "the shell's page played in Chrome" node game/crates/shell/page/check.mjs --browser "$chrome"
}

if [[ "$list" -eq 1 ]]; then
    gates
    hooks
    rust
    page_part
    cost_table
    rm -rf "$work"
    exit 0
fi

echo "ci-local: logs in $work"
lanes=()
if wanted gates; then gates & lanes+=("$!"); fi
if wanted hooks; then hooks & lanes+=("$!"); fi
if wanted rust; then rust & lanes+=("$!"); fi
# It builds in the folder `rust` builds in, and Cargo lets one of them build at a time.
if wanted cost-table; then cost_table & lanes+=("$!"); fi
[[ ${#lanes[@]} -eq 0 ]] || wait "${lanes[@]}"

# By itself, after the lanes: what it waits for in the browser is time, and it builds in the folder `rust` builds in.
if wanted page; then page_part; fi

took="$(($(date +%s) - started))"
failed="$(grep -c '^FAILED' "$results")"
echo
echo "ci-local: $(grep -c '^ok' "$results") steps passed, $failed failed, in $((took / 60)) min $((took % 60)) s"
if [[ "$failed" -gt 0 ]]; then
    awk -F '\t' '$1 == "FAILED" {print "  FAILED " $2 ": " $3 "\n         " $5}' "$results"
fi
echo "not run here:"
if [[ -n "$only" ]]; then
    for part in $PARTS; do wanted "$part" || echo "  $part: not asked for (--only)"; done
fi
awk -F '\t' '{print "  " $1 ": " $2}' "$skipped"
if ! git merge-base --is-ancestor origin/main HEAD 2>/dev/null; then
    echo "  the merge with main: origin/main has commits this branch has not; GitHub tests the two together"
fi
[[ -z "$dirty" ]] || echo "  the commit itself: this tree has changes that are not committed, and they were tested with it"
echo "  bounds on how fast something runs: they are held at GitHub alone (verify)"
if [[ "$failed" -gt 0 ]]; then exit 1; fi
rm -rf "$work"
