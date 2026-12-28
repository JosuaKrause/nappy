#!/usr/bin/env bash
# Runs on this machine what .github/workflows/ci.yml runs at GitHub, and says at the end what it did
# not run. A pull request's tests at GitHub start only once it is ready to be merged
# (tools/request-ci.sh), so this is how a builder finds out before that.
#
#   tools/ci-local.sh                         everything, two Godot processes side by side
#   tools/ci-local.sh --jobs 4                everything, four
#   tools/ci-local.sh --only gates,hooks      two parts that need no Godot
#
# The parts are CI's jobs by name: gates, hooks, rust, page, cost-table, game, shards, browser. `step` below
# names each step once, and tools/test_ci_workflow.py fails when a step of ci.yml has none here.
#
# The order: the boot check first, since it bakes the atlases and imports the project for all the
# rest; the runner's fixtures alone, since one writes a script that does not compile under src/; then
# the checks that need no Godot, a lane for each of the three jobs, beside the lanes of Godot runs, which
# take the shards one by one. The
# suites run as CI's shards do, through `tools/test.sh --shard I/N --shuffle SEED`, so each process
# is a twelfth of the suite and its memory is given back when it ends.
#
# CI_LOCAL_GATE is a command put in front of every Godot run, for a machine that several builders
# share and that limits how many run at once (a script that waits for a free place and then runs its
# arguments). Empty by default.
#
# Bash 3.2-safe, like the rest of tools/ -- see tools/lint.sh's own header.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PARTS="gates hooks rust page cost-table game shards browser"

usage() {
    cat <<'USAGE'
usage: tools/ci-local.sh [--help|-h] [--jobs N] [--shards N] [--only PART[,PART...]] [--pr N]
                         [--shuffle SEED] [--browser PATH] [--list]

Runs what CI runs, on this machine and on the tree as it stands, goes on after a failure, and ends
with what passed, what failed (with its log) and what it did not run. Exits 0 only when everything
it ran passed; a part it could not run is named and does not fail it.

  --jobs N          Godot processes side by side for the suites: default 2. Each takes up to about
                    1 GB of memory, more when --shards cuts fewer parts. The checks that need no
                    Godot run beside them in three more processes.
  --shards N        How many parts the suites are cut into, each one process: default the count CI
                    uses. More parts are shorter ones.
  --only PARTS      Only these: gates, hooks, rust, page, cost-table, game, shards, browser (CI's job names).
  --pr N            The pull request whose description the gates read; without it, the
                    branch's own open one, and with none those checks are named as not run.
  --shuffle SEED    The seed of the suites' order: default a new one, printed, so a failure can be
                    run again.
  --browser PATH    A Chrome for the page and browser parts; without it google-chrome or chromium on
                    PATH, and with none each part is named as not run.
  --list            Print the steps and run nothing.

A branch skips what CI skips for its committed changes, unless --only names it: game, shards and browser
where they are docs and the new game in Rust alone, page where the new game's page is built from and tried
by none of them. CI_LOCAL_GATE names a command put in front of every Godot run.

  tools/ci-local.sh --jobs 4
  tools/ci-local.sh --only gates,hooks,cost-table
USAGE
}

bad() { echo "$1" >&2; echo >&2; usage >&2; exit 2; }

jobs=2
shards="$(sed -n 's/^  SHARD_COUNT: *\([0-9][0-9]*\).*/\1/p' "$root/.github/workflows/ci.yml" | head -n 1)"
only=""
pr=""
seed=""
browser=""
list=0
while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        --list) list=1; shift ;;
        --jobs|--shards|--pr|--shuffle)
            [[ $# -ge 2 && "$2" =~ ^[0-9]+$ ]] || bad "$1 needs a whole number"
            [[ "$1" == --shuffle || "$2" -ge 1 ]] || bad "$1 needs 1 or more"
            case "$1" in
                --jobs) jobs="$2" ;;
                --shards) shards="$2" ;;
                --pr) pr="$2" ;;
                --shuffle) seed="$2" ;;
            esac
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
# The same for a step that starts Godot, behind the machine's gate where there is one.
godot_step() {
    local part="$1" name="$2"
    shift 2
    # shellcheck disable=SC2086 # the gate may be a command with arguments of its own
    step "$part" "$name" ${CI_LOCAL_GATE:-} "$@"
}

flags=""
if [[ "$list" -eq 0 ]]; then
    git fetch --quiet origin main 2>/dev/null || echo "note: could not fetch origin/main; the base is the copy here" >&2
    flags="$(uv run python tools/ci_classify.py --base origin/main)" || exit 1
fi
is() { grep -qE "^$1=true" <<<"$flags"; }
dirty="$(git status --porcelain | head -n 1)"
skips_old_game=0
if is skips_old_game && [[ -z "$dirty" ]]; then skips_old_game=1; fi
skips_new_page=0
if is skips_new_page && [[ -z "$dirty" ]]; then skips_new_page=1; fi
[[ -n "$pr" || "$list" -eq 1 ]] || pr="$(gh pr view --json number,state -q 'select(.state == "OPEN") | .number' 2>/dev/null)" || pr=""

# Whether a part that tests the Godot game runs, saying so when it does not.
wants_game() {
    wanted "$1" || return 1
    if [[ "$skips_old_game" -eq 1 && -z "$only" ]]; then
        not_run "$1" "the branch changes docs and the new game alone, and CI skips it too"
        return 1
    fi
}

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
    step gates "the layers" uv run python tools/check_layers.py
    step gates "the table of the old suites" uv run python tools/suites_table.py --check
    step gates "members only tests read" uv run python tools/check_test_only_members.py --base origin/main
    step gates "items of game/ only tests name" uv run python tools/lib_game_members.py --base origin/main
    step gates "fields read by another class" uv run python tools/check_field_reads.py --base origin/main
    step gates "the telemetry kinds" uv run python tools/ci_telemetry_kinds.py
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
    step rust "the new game" ./tools/game.sh check
    step rust "what its check has to catch" ./tools/test_game.sh
    step rust "the bake without Godot" ./tools/bake-atlases.sh --test-without-godot
    step rust "that bake and the check of it" ./tools/bake-atlases.sh --without-godot
    step rust "that bake and the check of it" ./tools/bake-atlases.sh --without-godot --check
}

# Takes the piece of work $1 for the lane that asks, once: fails when another has it. A file made with
# noclobber, which the kernel gives to one asker alone. `mkdir` does not do here: the one of uutils
# (Ubuntu's since 25.10) looks first and makes it then, and let two lanes run the same shard.
take() { (set -C; : > "$work/taken-$1") 2>/dev/null; }

# One lane of Godot runs: takes the next piece of work nobody has taken, until none is left.
godot_lane() {
    local i
    if [[ "$cost_table" -eq 1 ]] && take cost-table; then
        godot_step cost-table "the cost table" ./tools/cost-table.sh --check
    fi
    [[ "$suites" -eq 1 ]] || return 0
    for ((i = 1; i <= shards; i++)); do
        take "$i" || continue
        godot_step shards "shard $i of $shards" ./tools/test.sh --shard "$i/$shards" --shuffle "$seed"
    done
}

# Sets `chrome` to a Chrome this machine can run a page in, and says for part $1 why it has none.
find_chrome() {
    local node_major
    chrome="$browser"
    [[ -n "$chrome" ]] || chrome="$(command -v google-chrome || command -v chromium || command -v chromium-browser || true)"
    node_major="$(node --version 2>/dev/null | sed 's/^v\([0-9]*\).*/\1/')"
    [[ "$list" -eq 0 ]] || return 0
    if [[ -z "$chrome" ]]; then not_run "$1" "no Chrome on this machine (--browser PATH)"; return 1; fi
    if [[ "${node_major:-0}" -lt 22 ]]; then not_run "$1" "it needs Node 22 or newer"; return 1; fi
}

page_part() {
    local chrome
    if [[ "$skips_new_page" -eq 1 && -z "$only" ]]; then
        not_run page "the branch changes nothing the new game's page is built from or tried by, and CI skips it too"
        return 0
    fi
    find_chrome page || return 0
    if step page "the new game's page" ./tools/game.sh page; then
        step page "the new game's page played in Chrome" node game/crates/the-game/page/try.mjs \
            --browser "$chrome" --pictures "$work/new-page-result"
        mkdir -p "$work/new-page-result/kept"
        step page "the new game's page closed and opened again" node game/crates/the-game/page/kept.mjs \
            --browser "$chrome" --pictures "$work/new-page-result/kept"
    fi
    step page "the shell's try-out page" ./tools/game.sh page one_box || return 0
    step page "the shell's page played in Chrome" node game/crates/shell/page/check.mjs --browser "$chrome"
}

browser_part() {
    local chrome
    find_chrome browser || return 0
    step browser "the Web engine's template" ./tools/build-web-template.sh || return 0
    godot_step browser "the engine's own check" ./tools/check-web-engine.sh --browser "$chrome" --output "$work/engine-check"
    godot_step browser "the Web export" env RELEASE_TAG=ci-local ./tools/export-web.sh || return 0
    godot_step browser "the game played in Chrome" node tools/web-template/browser-check.mjs \
        --export build/web --output "$work/browser-result" --browser "$chrome"
}

seed="${seed:-$started}"
cost_table=0
suites=0
if wanted cost-table; then cost_table=1; fi
if wants_game shards; then suites=1; fi

if [[ "$list" -eq 1 ]]; then
    step game "boot" ./tools/check.sh
    step game "fixtures" ./tools/test_runner_fixtures.sh
    gates
    hooks
    rust
    page_part
    step cost-table "cost table" ./tools/cost-table.sh --check
    step shards "every shard" ./tools/test.sh --shard "I/$shards" --shuffle SEED
    browser_part
    rm -rf "$work"
    exit 0
fi

echo "ci-local: logs in $work; $jobs Godot process(es) side by side, suites in $shards parts, order seed $seed"
booted=1
game=0
if wants_game game; then game=1; fi
if [[ "$game" -eq 1 || "$suites" -eq 1 ]]; then
    godot_step game "the boot check" ./tools/check.sh || booted=0
fi
if [[ "$game" -eq 1 && "$booted" -eq 1 ]]; then
    godot_step game "what the runner has to fail" ./tools/test_runner_fixtures.sh
fi
if [[ "$booted" -eq 0 ]]; then
    not_run "whatever starts the game" "the boot check failed"
    suites=0
fi

lanes=()
if wanted gates; then gates & lanes+=("$!"); fi
if wanted hooks; then hooks & lanes+=("$!"); fi
if wanted rust; then rust & lanes+=("$!"); fi
for ((lane = 0; lane < jobs; lane++)); do
    godot_lane &
    lanes+=("$!")
done
wait "${lanes[@]}"

# By itself, after the lanes: what it waits for in the browser is time, and it builds in the folder `rust` builds in.
if wanted page; then page_part; fi

if wants_game browser; then
    if [[ "$booted" -eq 1 ]]; then browser_part; fi
fi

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
