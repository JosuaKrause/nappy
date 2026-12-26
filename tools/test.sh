#!/usr/bin/env bash
# Run the headless test suite.
#
#   tools/test.sh                 everything, sharded across TEST_SHARDS local processes
#   tools/test.sh crowd balance   only the suites whose file name contains one of these
#   tools/test.sh --serial        everything, in one process (what a shard failure is debugged in)
#   tools/test.sh --plan          print the shard split and run nothing
#   tools/test.sh --shard 3/12    run only shard 3 of 12 -- what one CI matrix leg runs
#   tools/test.sh --shuffle 7 ... the suites in an order drawn from seed 7 (any mode above takes it);
#                                  the runner prints the order and a command that replays it
#   tools/test.sh --repeat 3 ...  the chosen suites three times in one process (any mode but
#                                  --record-costs); a failure names its pass
#   tools/test.sh --record-costs  run everything locally, then refresh tests/suite_costs.txt from it
#                                  (tools/ci-costs.sh refreshes the same file from recent CI runs'
#                                  own timings instead, with no local run needed)
#   (the three full-run modes -- default, --serial, --record-costs -- exit 3 while another test run is alive)
#
# A full run is sharded -- locally across several Godot processes, in CI across matrix jobs, one
# runner per shard. The reason is the shape of the suite rather than a preference: the work is
# one core's worth of arithmetic per process, the suites are independent, and the whole run is
# minutes of them even with no single suite dominating -- see tests/suite_costs.txt for the
# current spread. Serially that is minutes of one core while the rest of the machine (or fleet)
# idles, and minutes is long enough that the gate becomes something people skip.
#
# **Sharding changes nothing about what is checked.** Every suite still runs, every check still
# runs, and the count printed at the end is the sum (locally; in CI the final `test` job stands
# for the whole matrix). What it must never do is quietly run *fewer* suites than a serial run
# would, which is why the shards are built from the files on disk rather than from a list
# somebody maintains — see `_plan_the_shards`. The same cost file gives the same split, whoever
# runs it, because every plan goes through `_cost_of` and `_plan_the_shards`. A local run reads the
# committed `tests/suite_costs.txt`; CI's `plan` job freezes one table per run (the newest it saved
# in its cache, else that same committed file) and hands it to every shard through
# TEST_SUITE_COSTS. So a local `--shard I/12` runs CI's shard I only when TEST_SUITE_COSTS names
# that run's table: the `plan` job's log prints it whole, and every shard's log prints the split.
#
# **`--shuffle SEED` and `--repeat N` reach the runner unchanged, in every mode, and change nothing
# about the plan**: which suites land on which shard is decided from the cost table before either
# is looked at, and only the order within one process is drawn from the seed (every shard of a
# sharded run gets the same seed, so each shard's order is a function of the seed and its own
# list). The runner prints each pass's order with a command replaying it, whichever shard it was.
# A repeated run prints its timings in a shape the cost readers do not match (tests/run_tests.gd),
# and `--record-costs` refuses `--repeat` besides.
#
# **A full run refuses to start while another test run is alive on the machine.** Full-run modes are
# the sharded default, `--serial` and `--record-costs`: each is minutes of several Godot processes,
# and several of them at once (agents in different worktrees, say) have used tens of gigabytes. Before
# any work, the script looks for a Godot process running the test scene (`--headless` and
# `tests/tests.tscn` on its command line -- the scene whose script is tests/run_tests.gd), from any
# worktree, excluding this script's own ancestors, and exits 3 naming the processes it saw. A named-suite
# run, `--shard I/N` (one CI runner's share) and `--plan` are never refused. TEST_ALLOW_PARALLEL_RUN=1
# skips the check (a builder's proposal, for the player's own runs on a machine they know is idle enough).
# The guard is not complete: a named-suite filter that matches every suite is a full run it does not
# refuse, and a full run still baking atlases or importing has no test process yet for another to see.
#
# A shard that hangs is killed after a limit that follows the plan (see SHARD_TIMEOUT_OVERRIDE_S
# below) and reported by name rather than left to block the run forever -- see
# `run_one_process`'s own docstring.
#
# A process whose log passes LOG_LIMIT_MB is killed and reported in every mode (see below). Ending a
# run, at a limit or on the way out (INT, TERM and HUP included), ends every process of the run, what
# the engine started among them (see `end_family`), and removes everything written to scratch.
set -uo pipefail
shopt -s nullglob

# shellcheck source=tools/lib_platform.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib_platform.sh"
GODOT="$(platform_godot)"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# The longest suite sets a floor on wall time: see tests/suite_costs.txt for what it currently
# is. Locally, four shards is a reasonable default for one machine's cores; CI's matrix instead
# picks its own shard count by that floor (see .github/workflows/ci.yml) and always tells this
# script which shard to run via --shard, which sets SHARDS itself. Override this default for a
# machine with a different CPU or memory budget.
SHARDS="${TEST_SHARDS:-4}"

# How long a process the engine started may go on holding the engine's output after the engine has
# ended, before it is killed.
ORPHAN_GRACE_S=2

# How long the local parallel run below waits on one shard before killing it and reporting it
# hung. **The limit follows the plan rather than a fixed number**: the bin-packing below already
# knows each shard's planned seconds from tests/suite_costs.txt, and a shard is killed only after
# SHARD_LIMIT_FACTOR_PCT percent of its own planned time plus SHARD_LIMIT_FLOOR_S. A fixed number
# goes stale whenever the suites grow or the shard count changes, and then kills a healthy shard.
# The factor (2.5x) is the room a loaded machine needs -- other agents' Godot processes share the
# cores, and a shard that takes twice its planned time is slow, not hung. The floor covers the
# engine's start-up and a shard whose planned time is small, where a factor alone is too tight.
# A real hang is still named, at a limit a small multiple of what the shard should take.
# TEST_SHARD_TIMEOUT_S, when set, replaces the limit of every shard with that many seconds.
# Only this one path uses it -- `--serial` and `--shard I/N` run more suites in one process than
# any single shard carries and are never bounded by a limit sized for a shard's share of the work.
SHARD_TIMEOUT_OVERRIDE_S="${TEST_SHARD_TIMEOUT_S:-}"
SHARD_LIMIT_FACTOR_PCT=250
SHARD_LIMIT_FLOOR_S=120

# **The most one test process may print before it is killed**, in MiB. An error raised every frame by
# a suite that waits for something which then never happens repeats without end, and the copy of
# the output in $TMPDIR fills the volume, which stops everything else on the machine that writes
# there. The limit is far above what a working run prints. The size is read every 0.2 s, so a log
# can end up past the limit by what is written in that time. TEST_LOG_LIMIT_MB replaces it.
LOG_LIMIT_MB="${TEST_LOG_LIMIT_MB:-50}"

# Where the measured per-suite costs live and what an unmeasured suite is assumed to cost. See
# tests/suite_costs.txt's own header for what the file is and how it is refreshed.
COST_FILE="${TEST_SUITE_COSTS:-$PROJECT_DIR/tests/suite_costs.txt}"
DEFAULT_COST_MS=5000

usage() {
    cat <<'EOF'
usage: tools/test.sh [--help|-h] [--serial|--plan|--record-costs|--shard I/N] [--shuffle SEED] [--repeat N] [suite-name-substring...]

Runs the headless test suite (tests/tests.tscn). With no arguments, runs everything, sharded
across TEST_SHARDS (default 4) Godot processes, planned from tests/suite_costs.txt (or the
file TEST_SUITE_COSTS names). A shard is killed and reported hung after 2.5x its own planned
time plus 120 s, so the limit follows the plan; TEST_SHARD_TIMEOUT_S=<whole seconds> replaces
the limit of every shard. --serial and --shard I/N are never bounded by it. In every mode a
Godot process whose log passes 50 MB is killed and the run fails, naming the first error lines:
an error that repeats every frame would otherwise fill the temporary volume. The limit is far
above what a working run prints; TEST_LOG_LIMIT_MB=<whole MB, 1 or more> replaces it. Whatever
the engine started is killed with it, and one still holding its output 2 s after the engine has
ended is killed too. A
suite-name-substring argument filters to the suites whose file name contains it and runs
unfiltered/unsharded, in one process; that filtered run also accepts any flag the test scene
itself reads off OS.get_cmdline_user_args(), which is why this script does not
reject an argument it does not itself recognise (the runner checks only its own options)
-- only --serial, --plan, --record-costs, --shard, --shuffle, --repeat, --help and -h are
its own.

A full run (no suite names, or --serial, or --record-costs) refuses to start, exit 3, while another
Godot process running the test scene (tests/tests.tscn, from any worktree) is alive, and prints the
processes it saw: several full runs at once have used tens of gigabytes. Named-suite runs, --shard
I/N and --plan are never refused. TEST_ALLOW_PARALLEL_RUN=1 skips the check (the builder's
proposal, for the player's own runs; an agent never sets it).
  --serial          everything, in one process (what a shard failure is debugged in)
  --plan            print the shard split (TEST_SHARDS processes) with each shard's planned
                     time and kill limit, and run nothing
  --record-costs    run everything sharded, then rewrite tests/suite_costs.txt from this run's
                     own per-suite lines (tools/ci-costs.sh rewrites the same file from recent CI
                     runs' own lines instead, without a local run)
  --shard I/N       run only shard I of N (1-indexed), planned the same way every other shard
                     is, and let the runner's own PARTIAL RUN note say so -- one shard is never
                     a green build by itself
  --shuffle SEED    run the suites in an order drawn from SEED (a whole number, 0 or more): the same
                     seed gives the same order. Combines with every mode; the shard plan is the same,
                     only the order inside a process shuffles. The runner prints the order and a
                     command that replays it, which is how a failure found in CI is reproduced
  --repeat N        run the chosen suites N times in one process (N is 1 or more); with --shuffle
                     each pass has its own order from a seed derived from SEED, and a failure names
                     its pass. Not with --record-costs

  tools/test.sh
  tools/test.sh crowd balance
  tools/test.sh --serial
  tools/test.sh --shard 3/12
  tools/test.sh --shuffle 42 crowd balance
  tools/test.sh --shard 3/12 --shuffle 42
  tools/test.sh --repeat 3 --shuffle 42 crowd
EOF
}

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
esac

# Whole seconds only: the watchdog in `run_one_process` is a `read -t`, which takes nothing else
# (bash 3.2 rejects `1.5`, and a rejected read would kill every shard at once). Checked after
# `--help`, so the usage prints whatever the environment holds.
if [[ -n "$SHARD_TIMEOUT_OVERRIDE_S" && ! "$SHARD_TIMEOUT_OVERRIDE_S" =~ ^[0-9]+$ ]]; then
    echo "tools/test.sh: TEST_SHARD_TIMEOUT_S must be whole seconds, got '$SHARD_TIMEOUT_OVERRIDE_S'" >&2
    exit 2
fi

if [[ ! "$LOG_LIMIT_MB" =~ ^[1-9][0-9]{0,8}$ ]]; then
    echo "tools/test.sh: TEST_LOG_LIMIT_MB must be a whole number of MB, 1 or more, got '$LOG_LIMIT_MB'" >&2
    exit 2
fi

if [[ ! -x "$GODOT" ]]; then
    echo "godot not found at $GODOT (override with GODOT=...)" >&2
    exit 127
fi

# --shuffle and --repeat, pulled out of the arguments wherever they stand and checked here, before
# any work; the rest stays in "$@" for the mode and the filters below. Both go to the runner
# unchanged (it checks them again, for a direct run of the scene).
runner_flags=()
rest=()
seed_given=0
repeat_given=0
repeat_value=1
while [[ $# -gt 0 ]]; do
    case "$1" in
        --shuffle|--repeat)
            flag="$1"
            value="${2:-}"
            if [[ $# -lt 2 ]] || [[ ! "$value" =~ ^[0-9]{1,18}$ ]]; then
                echo "tools/test.sh: $flag wants a whole number after it, e.g. $flag 7 (got '${value}')" >&2
                echo >&2
                usage >&2
                exit 2
            fi
            if [[ "$flag" == "--shuffle" ]]; then
                if (( seed_given )); then
                    echo "tools/test.sh: --shuffle is given twice" >&2; echo >&2; usage >&2; exit 2
                fi
                seed_given=1
            else
                if (( repeat_given )); then
                    echo "tools/test.sh: --repeat is given twice" >&2; echo >&2; usage >&2; exit 2
                fi
                if (( 10#$value < 1 )); then
                    echo "tools/test.sh: --repeat wants 1 or more (got '$value')" >&2
                    echo >&2
                    usage >&2
                    exit 2
                fi
                repeat_given=1
                repeat_value=$(( 10#$value ))
            fi
            runner_flags+=("$flag" "$value")
            shift 2
            ;;
        *) rest+=("$1"); shift ;;
    esac
done
set -- ${rest[@]+"${rest[@]}"}

serial=0
plan_only=0
record_costs=0
shard_arg=""
case "${1:-}" in
    --serial)       serial=1; shift ;;
    --plan)         plan_only=1; shift ;;
    --record-costs) record_costs=1; shift ;;
    --shard)
        shard_arg="${2:-}"
        if [[ -z "$shard_arg" ]]; then
            echo "tools/test.sh: --shard needs an I/N argument, e.g. --shard 3/12" >&2
            echo >&2
            usage >&2
            exit 2
        fi
        shift 2
        ;;
esac

# --shard and --record-costs run the whole planned suite, not a hand-picked subset, so neither
# takes suite-name filters -- anything left over is a mistake to reject rather than to guess at.
if [[ ( -n "$shard_arg" || $record_costs -eq 1 ) && $# -gt 0 ]]; then
    echo "tools/test.sh: --shard and --record-costs take no suite-name filters" >&2
    echo >&2
    usage >&2
    exit 2
fi

if [[ $record_costs -eq 1 && $repeat_given -eq 1 ]]; then
    echo "tools/test.sh: --record-costs takes no --repeat (a repeated run is not a measurement of one run)" >&2
    echo >&2
    usage >&2
    exit 2
fi

shard_index=""
if [[ -n "$shard_arg" ]]; then
    if [[ ! "$shard_arg" =~ ^[0-9]+/[0-9]+$ ]]; then
        echo "tools/test.sh: --shard wants I/N, e.g. --shard 3/12 (got '$shard_arg')" >&2
        echo >&2
        usage >&2
        exit 2
    fi
    shard_index="${shard_arg%%/*}"
    SHARDS="${shard_arg#*/}"
    if [[ "$SHARDS" -lt 1 || "$shard_index" -lt 1 || "$shard_index" -gt "$SHARDS" ]]; then
        echo "tools/test.sh: --shard I/N wants 1 <= I <= N (got '$shard_arg')" >&2
        echo >&2
        usage >&2
        exit 2
    fi
    shard_index=$(( shard_index - 1 ))
fi

# The guard described in the header: full-run modes only (no suite names, no --shard, not --plan).
if [[ $plan_only -eq 0 && -z "$shard_arg" && $# -eq 0 && "${TEST_ALLOW_PARALLEL_RUN:-}" != "1" ]]; then
    # This script's own ancestors are never "another run" (a wrapper whose command line names the scene).
    own=" "
    p=$$
    while [[ -n "$p" && "$p" -gt 1 ]]; do
        own+="$p "
        p="$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')"
    done
    others="$(ps -axo pid=,command= | grep -F 'tests/tests.tscn' | grep -F -e '--headless' | grep -v 'grep' \
        | while read -r pid cmd; do [[ "$own" == *" $pid "* ]] || echo "  $pid $cmd"; done)"
    if [[ -n "$others" ]]; then
        echo "tools/test.sh: refusing a full run -- another test run is alive on this machine:" >&2
        echo "$others" >&2
        echo "Several full runs at once use tens of gigabytes. Wait for it, run named suites (tools/test.sh crowd)," >&2
        echo "or leave the full run to CI." >&2
        exit 3
    fi
fi

# --------------------------------------------------------------- every way out ---
# What this shell has going, for `on_exit`: the engine of the process being run, the reader of its
# pipe, its scratch folder, the staged fixtures and the shards' log folder. The shard subshells are
# read from the shell's own job table.
godot_pid=""
reader_pid=""
run_dir=""
staged=()
work_dir=""

## Whether $1 is the pid of a job of this shell that is still running. A pid is signalled, or taken for
## the process it was, only while this holds: the shell reaps a child that ends on its own, with or
## without a `wait`, and the system may then give the pid to anybody.
still_running() {
	local job
	for job in $(jobs -pr); do
		[[ "$job" != "$1" ]] || return 0
	done
	return 1
}

## The pids of every process below $1 in the process table, one per line.
descendants_of() {
	ps -axo pid=,ppid= | awk -v root="$1" '
		{ parent[$1] = $2 }
		END {
			for (pid in parent) {
				up = pid
				for (depth = 0; depth < 100 && (up in parent); depth++) {
					if (parent[up] == root) { print pid; break }
					up = parent[up]
				}
			}
		}'
}

## The pids of every process that holds the run's pipe, the reader and this script aside, one per
## line. The pipe's folder is made for this run, so whatever holds it is of this run. Linux reads the
## open files under /proc; macOS has no /proc and asks `lsof`, which it ships.
pipe_holders() {
	[[ -n "$run_dir" && -p "$run_dir/pipe" ]] || return 0
	if [[ "$(platform_name)" != darwin && -d /proc/self/fd ]]; then
		# Each link's target is compared as a plain string: `find -lname` would read the path as a
		# pattern, and a `[` in TMPDIR would then match nothing.
		find /proc/[0-9]*/fd -maxdepth 1 -type l -printf '%p\t%l\n' 2>/dev/null \
			| PIPE_PATH="$run_dir/pipe" awk '{ tab = index($0, "\t") }
				substr($0, tab + 1) == ENVIRON["PIPE_PATH"] { split($0, part, "/"); print part[3] }' \
			| sort -u
	else
		lsof -t -- "$run_dir/pipe" 2>/dev/null
	fi | grep -vx -e "$$" -e "${reader_pid:-$$}"
}

## Kills every process of the run that is still there: the engine, every process below it in the
## process table, and every process that holds the run's pipe.
##
## **Two ways of finding them, since neither sees all.** Whatever the engine starts writes to the
## pipe unless it redirects itself, and holds it whatever session it put itself in
## (`OS.create_process` starts one) and whether or not its parent still lives; a process group would
## miss it, and macOS has no `setsid` to make a session of the whole run. One that redirected itself
## is still below the engine in the process table while the engine lives, so the engine is stopped,
## not killed, until that table has been read: it can start nothing more, and its children keep it
## as their parent.
end_family() {
	local pids round
	if still_running "$godot_pid" && kill -STOP "$godot_pid" 2>/dev/null; then
		pids="$(descendants_of "$godot_pid")"
		# shellcheck disable=SC2086
		kill -KILL "$godot_pid" $pids 2>/dev/null
	fi
	# Again until none is left: one can start another between being listed and being killed.
	for (( round = 0; round < 50; round++ )); do
		pids="$(pipe_holders)"
		[[ -n "$pids" ]] || break
		# shellcheck disable=SC2086
		kill -KILL $pids 2>/dev/null
		sleep 0.1
	done
}

## Ends the run being made, if one is, and removes its scratch folder.
stop_run() {
	end_family
	if [[ -n "$godot_pid" ]]; then
		wait "$godot_pid" 2>/dev/null
		godot_pid=""
	fi
	if [[ -n "$reader_pid" ]]; then
		! still_running "$reader_pid" || kill -KILL "$reader_pid" 2>/dev/null
		wait "$reader_pid" 2>/dev/null
		reader_pid=""
	fi
	[[ -z "$run_dir" ]] || rm -rf "$run_dir"
	run_dir=""
}

on_exit() {
	local pid f
	# A second Ctrl-C must not cut the cleanup short.
	trap '' HUP INT TERM
	stop_run
	# The jobs still running here are the shard subshells, and a process whose start the signal cut
	# off from the line recording its pid. Each subshell ends its own engine and removes its own
	# folder on TERM; the log folder goes after they have.
	for pid in $(jobs -pr); do
		kill -TERM "$pid" 2>/dev/null
	done
	wait 2>/dev/null
	for f in ${staged[@]+"${staged[@]}"}; do
		rm -f "$f" "$f.uid"
	done
	[[ -z "$work_dir" ]] || rm -rf "$work_dir"
}

# A signal ends the script through `exit`, so the one EXIT trap covers every way out.
install_traps() {
	trap on_exit EXIT
	trap 'exit 129' HUP
	trap 'exit 130' INT
	trap 'exit 143' TERM
}
install_traps

# shellcheck source=tools/lib_godot_import.sh
source "$PROJECT_DIR/tools/lib_godot_import.sh"
# shellcheck source=tools/lib_suite_costs.sh
source "$PROJECT_DIR/tools/lib_suite_costs.sh"

# The atlas pages, before the import pass that has to see them; no work when they are current.
# `--plan` runs nothing, so it needs neither the bake nor the import.
if [[ $plan_only -eq 0 ]]; then
    "$PROJECT_DIR/tools/bake-atlases.sh" || exit 1

    # The import pass, once and before anything runs in parallel. Several Godot processes importing
    # the same project at the same time race on `.godot/`, and the failure looks like a missing
    # `class_name` rather than like a race.
    godot_import "$GODOT" "$PROJECT_DIR" >/dev/null 2>&1
fi

## Runs one Godot test process and classifies it the way tools/check.sh already classifies a
## boot: Godot can print an engine `ERROR:`, a `push_error()` or a completed `SCRIPT ERROR` /
## `Parse Error` and still exit 0, because `run_tests.gd` only counts failed `check()` /
## `close_to()` calls into its own array and that array is all `SceneTree.quit()` looks at. So the
## combined stdout+stderr is teed to a scratch file and grepped after the process ends, rather
## than trusting the exit code alone. `tee` rather than plain capture-then-print, so every existing
## caller keeps seeing output exactly where it already goes -- a live terminal for a filtered run,
## a redirected file for one shard of a local sharded run -- and only the returned status changes.
##
## **`RUN_TIMEOUT_S`, when set, bounds the wait and kills a process that outlives it** -- unset by
## every caller except the local parallel run below, which is the one path whose own "produced no
## count" branch further down turns a kill into a diagnosed failure rather than a silent one.
## `--serial` and `--shard I/N` run more suites in this one process than any single shard carries
## and must never be cut short by a limit sized for a shard's share of the work, so they leave it
## unset and wait however long the whole run actually takes. The log limit above bounds every
## process, whatever the caller.
##
## The output goes through a FIFO to a reader rather than through a `|`, so that `$!` is Godot's
## own PID, the reader can be waited for before the log is read, and the FIFO names every process of
## the run (`end_family`). The reader is `tee`, or `cat` for a shard with a timeout, whose output
## goes to a log anyway and is printed once the process has ended.
##
## **The wait is a loop of short sleeps**, reading the log's size and the clock: a signal to this
## script is then handled within one sleep, so nothing is left behind writing. The loop lasts as long
## as the reader does, which is as long as any process holds the pipe, so the limit holds for what
## the engine started too.
## Godot's own leak reports at shutdown, one regular expression for both places that read a log: a
## RID the process never freed (`WARNING: 1 RID of type "CanvasItem" was leaked.`), ObjectDB
## instances (`WARNING: ObjectDB instances leaked at exit`) and a resource or an allocator page
## still held (`ERROR: N resources still in use at exit`, `Pages in use exist at exit`). The
## engine prints them after the runner's closing line, so neither the closing line nor the check
## count sees them, and it exits 0 over them. No suite is allowed one: it is a retain bug, and
## there is no allow-list.
LEAK_AT_EXIT_RE='^(WARNING|ERROR): .*(leaked|still in use at exit|exist at exit)'

## Prints, on stderr, the leak reports in the log named by $1 and the suites that could own them,
## and returns 0; returns 1, printing nothing, when the log carries none. The engine reports a leak
## once, as the process ends, and does not say which suite left it, so what is named is every suite
## the process ran, from its `-- <name>.gd` timing lines (a fixture's included): one suite is the owner, several are
## found by running them alone (`tools/test.sh test_x.gd`) or by halves.
report_exit_leaks() {
	local log="$1" label="$2" lines suites count
	lines="$(grep -E "$LEAK_AT_EXIT_RE" "$log")" || return 1
	suites="$(grep -E '^(-- |pass [0-9]+/[0-9]+ \| )[A-Za-z0-9_]+\.gd' "$log" | sed -E 's/^(-- |pass [0-9]+\/[0-9]+ \| )//' | awk '{print $1}' | sort -u)"
	count="$(printf '%s\n' "$suites" | grep -c . || true)"
	echo "tools/test.sh: the engine reported a leak at exit in $label -- a retain bug in one of its suites:" >&2
	printf '%s\n' "$lines" | sed 's/^/    /' >&2
	if [[ "$count" -eq 0 ]]; then
		echo "  no '-- <name>.gd' timing line printed, so the engine's own start-up or what the command line named left it" >&2
	elif [[ "$count" -eq 1 ]]; then
		echo "  the one suite that ran, and so the one that leaked: $suites" >&2
	else
		echo "  the engine does not say which of the $count suites that ran left it: $(printf '%s\n' "$suites" | paste -sd' ' -); run them alone to find it: tools/test.sh <suite>.gd" >&2
	fi
	return 0
}

## Whether the file named by $1 is larger than the log limit.
log_over_limit() {
	local size
	size="$(wc -c 2>/dev/null < "$1")"
	[[ "${size:-0}" -gt $(( LOG_LIMIT_MB * 1048576 )) ]]
}

## Says, on stderr, that the log named by $1 passed the limit, with its first error lines, or its
## first lines when it holds no engine error.
report_log_overrun() {
	local log="$1" what="error lines" lines
	lines="$(grep -E -m 10 -A 1 "SCRIPT ERROR|Parse Error|ERROR:" "$log")"
	if [[ -z "$lines" ]]; then
		what="lines"
		lines="$(head -n 20 "$log")"
	fi
	echo "tools/test.sh: the log passed ${LOG_LIMIT_MB} MB: the run repeats an error; the first $what are:" >&2
	printf '%s\n' "$lines" | cut -c1-300 | sed 's/^/    /' >&2
}

run_one_process() {
	local scratch status=0 over=0 timed_out=0 started orphaned_at=-1
	run_dir="$(mktemp -d "${TMPDIR:-/tmp}/nappy-test.XXXXXX")" || return 1
	# The path as the process table's open files spell it, with no symlink in it.
	run_dir="$(cd "$run_dir" && pwd -P)" || return 1
	scratch="$run_dir/log"
	mkfifo "$run_dir/pipe" || return 1
	if [[ -n "${RUN_TIMEOUT_S:-}" ]]; then
		cat < "$run_dir/pipe" > "$scratch" &
	else
		tee "$scratch" < "$run_dir/pipe" &
	fi
	reader_pid=$!
	# Everything after `--` reaches the runner as OS.get_cmdline_user_args().
	"$GODOT" --headless --path "$PROJECT_DIR" res://tests/tests.tscn -- "$@" \
			${runner_flags[@]+"${runner_flags[@]}"} > "$run_dir/pipe" 2>&1 &
	godot_pid=$!
	started=$SECONDS
	while [[ -n "$godot_pid" ]] || still_running "$reader_pid"; do
		if log_over_limit "$scratch"; then
			over=1
			break
		fi
		if [[ -n "$godot_pid" ]]; then
			if ! still_running "$godot_pid"; then
				# The shell keeps the status of a child it has reaped.
				wait "$godot_pid" 2>/dev/null
				status=$?
				godot_pid=""
				orphaned_at=$SECONDS
			elif [[ -n "${RUN_TIMEOUT_S:-}" ]] && (( SECONDS - started > RUN_TIMEOUT_S )); then
				timed_out=1
				break
			fi
		elif (( SECONDS - orphaned_at > ORPHAN_GRACE_S )) && [[ -n "$(pipe_holders)" ]]; then
			echo "tools/test.sh: the engine ended and a process it had started still held its output after ${ORPHAN_GRACE_S} s; it was killed" >&2
			break
		fi
		sleep 0.2
	done
	end_family
	if [[ -n "$godot_pid" ]]; then
		wait "$godot_pid" 2>/dev/null
		status=$?
		godot_pid=""
	fi
	# With nothing left writing, the reader ends at the pipe's end. A log past the limit is thrown
	# away, so its reader is not waited for.
	[[ $over -eq 0 ]] || ! still_running "$reader_pid" || kill -KILL "$reader_pid" 2>/dev/null
	wait "$reader_pid" 2>/dev/null
	reader_pid=""
	# A process that printed past the limit and ended between two reads is the same failure.
	if [[ $over -eq 1 ]] || log_over_limit "$scratch"; then
		# A shard's output is not on the screen yet: the lines the report below reads go out, not
		# the whole log.
		if [[ -n "${RUN_TIMEOUT_S:-}" ]]; then
			grep -E -m 300 '^(-- |FAIL |LEAK |ORDER |REPLAY |pass [0-9]+/[0-9]+ \| )' "$scratch" | cut -c1-300
		fi
		report_log_overrun "$scratch"
		stop_run
		return 1
	fi
	[[ -z "${RUN_TIMEOUT_S:-}" ]] || cat "$scratch"
	if grep -qE "SCRIPT ERROR|Parse Error|ERROR:" "$scratch"; then
		status=1
	fi
	# A leak is printed by the engine as the process ends, after the closing line below.
	if report_exit_leaks "$scratch" "this process"; then
		status=1
	fi
	# The runner's closing line is the only proof every suite ran: a suite that quits the tree ends
	# the process with exit 0 and no such line, and the suites after it never run. The line is
	# anchored, and must come after the last "-- " timing line, so a line a suite or a child process
	# happened to print earlier is not taken for it.
	local closing_at timing_at
	closing_at="$(grep -nE '^[0-9]+ checks, [0-9]+ failures$' "$scratch" | tail -n 1 | cut -d: -f1)"
	timing_at="$(grep -nE '^(-- |pass [0-9]+/[0-9]+ \| )' "$scratch" | tail -n 1 | cut -d: -f1)"
	if grep -qE '^QUIT  ' "$scratch" || [[ -z "$closing_at" ]] \
			|| [[ -n "$timing_at" && "$closing_at" -lt "$timing_at" ]]; then
		local why quit_line last_suite
		# The runner names the suite that was running when the tree went away (its QUIT line); the
		# last timing line is the fallback and names the suite before it.
		quit_line="$(grep -E '^QUIT  ' "$scratch" | tail -n 1)"
		last_suite="$(grep -E '^(-- |pass [0-9]+/[0-9]+ \| )test_' "$scratch" | tail -n 1 | sed -E 's/^(-- |pass [0-9]+\/[0-9]+ \| )//' | awk '{print $1}')"
		if [[ $timed_out -eq 1 ]]; then
			why="the process was killed at the shard timeout (${RUN_TIMEOUT_S}s)"
		elif [[ -n "$quit_line" ]]; then
			why="the tree was quit before the run finished"
		else
			why="the process ended early (a suite quit the tree, or the engine died)"
		fi
		echo "tools/test.sh: the run did not finish cleanly (no closing \"N checks, M failures\" line after the last timing line, or a QUIT line) -- $why; ${quit_line:-last suite to print its timing line: ${last_suite:-none}}" >&2
		status=1
	fi
	stop_run
	return "$status"
}

## Stages tests/runner_fixtures/<name>.gd.src to its real tests/runner_fixtures/<name>.gd path for
## one named argument, if that source exists and nothing is already sitting at the destination.
## Prints the staged path so the caller can remove it again.
##
## **Why a fixture is ever kept off its real .gd name.** A `.gd` anywhere in the project tree is
## something both Godot's global class-name scan and the atlas bake above walk, and when
## `.godot/`'s class-name cache is cold -- a fresh clone's first run, or any checkout with
## `.godot/` removed, which is the state every clone starts in since `.godot/` is gitignored -- an
## unparseable one among them makes every autoload that resolves through a `class_name` lookup
## fail to instantiate for that one process, not just the suite that named it. See
## tests/runner_fixtures/unparseable_suite.gd.src's own header for the measurement. Staging here
## happens after the bake and the import pass above have already run against a tree with no
## broken `.gd` in it, and only for the one process about to load it.
stage_runner_fixture() {
	local arg="$1" src dst
	case "$arg" in
		runner_fixtures/*.gd) ;;
		*) return 0 ;;
	esac
	src="$PROJECT_DIR/tests/${arg}.src"
	dst="$PROJECT_DIR/tests/${arg}"
	[[ -f "$src" ]] || return 0
	if [[ -f "$dst" ]]; then
		echo "tools/test.sh: $dst already exists on disk -- not staging over it" >&2
		return 1
	fi
	cp "$src" "$dst"
	printf '%s\n' "$dst"
}

# A filtered run is one process and says so loudly, which is the runner's own rule: a partial pass
# has to be impossible to mistake for a green build. `--serial` is the same path, unfiltered.
if [[ $# -gt 0 || $serial -eq 1 ]]; then
    # `on_exit` removes what is staged here, so a fixture never survives the one process it was
    # staged for.
    for arg in "$@"; do
        staged_path="$(stage_runner_fixture "$arg")" || exit 1
        if [[ -n "$staged_path" ]]; then
            staged+=("$staged_path")
        fi
    done
    run_one_process "$@"
    exit $?
fi
# ------------------------------------------------------------------- sharding ---

## Cost of a suite in milliseconds, read from tests/suite_costs.txt and only ever used to decide
## *which shard* it lands in. A stale number costs some balance and no correctness — the worst a
## wrong cost can do is make one shard finish later than another.
##
## **A missing row costs far more than a stale one, and that is the case to watch.** A suite
## nobody has measured yet is planned at DEFAULT_COST_MS below, with a warning, so a genuinely
## heavy new suite lands in a shard that was already full and adds its whole weight to the wall
## clock rather than vanishing silently. `tools/test.sh --record-costs` is how a fresh measurement
## replaces the default.
##
## **A linear scan of a file rather than an associative array, because macOS ships bash 3.2** —
## the last GPLv2 release, which has no `declare -A`. It does not fail on one either: it quietly
## makes an *indexed* array, and every `${COST[test_crowd_bodies.gd]}` then gets its subscript evaluated
## as arithmetic. The first version of this file did exactly that, every cost came back empty, and
## the bin-packer below put all twenty-three suites in one shard — a "parallel" run that was
## serial and looked fine apart from being no faster. A few dozen lines read per suite is free
## next to a suite that takes minutes.
_cost_of() {
	local file="$1" name ms
	if [[ -f "$COST_FILE" ]]; then
		while read -r name ms; do
			case "$name" in
				''|'#'*) continue ;;
			esac
			if [[ "$name" == "$file" ]]; then
				printf '%s\n' "$ms"
				return
			fi
		done < "$COST_FILE"
	fi
	echo "tools/test.sh: no measured cost for $file in $(basename "$COST_FILE") — planning it at the default ${DEFAULT_COST_MS}ms; run tools/test.sh --record-costs once it has run to fix this" >&2
	printf '%s\n' "$DEFAULT_COST_MS"
}

shard_filters=()
shard_cost=()
shard_limit=()

## The seconds shard $1 may run before it is killed: the override when set, else the plan's rule.
_limit_of() {
	if [[ -n "$SHARD_TIMEOUT_OVERRIDE_S" ]]; then
		printf '%s\n' "$SHARD_TIMEOUT_OVERRIDE_S"
	else
		printf '%s\n' "$(( shard_cost[$1] * SHARD_LIMIT_FACTOR_PCT / 100 / 1000 + SHARD_LIMIT_FLOOR_S ))"
	fi
}

## Assigns every `tests/test_*.gd` on disk to the shard with the least work in it so far, heaviest
## suite first — which is the standard greedy bin-packing and is well inside "good enough" for a
## few dozen items.
##
## **The suites are discovered from disk, never listed here.** A hand-maintained list is one
## forgotten line away from a new suite that never runs while the gate still prints "0 failures",
## and that is the one failure this whole file must not have. The filter passed to the runner is
## the full file name, which its substring matching resolves to exactly one suite.
_plan_the_shards() {
	local i
	for ((i = 0; i < SHARDS; i++)); do
		shard_filters[i]=""
		shard_cost[i]=0
	done

	local weighted=()
	local path file
	for path in "$PROJECT_DIR"/tests/test_*.gd; do
		file="$(basename "$path")"
		weighted+=("$(printf '%09d %s' "$(_cost_of "$file")" "$file")")
	done
	if [[ ${#weighted[@]} -eq 0 ]]; then
		echo "no test suites found in $PROJECT_DIR/tests" >&2
		exit 1
	fi

	local line lightest
	while IFS= read -r line; do
		file="${line#* }"
		lightest=0
		for ((i = 1; i < SHARDS; i++)); do
			if (( shard_cost[i] < shard_cost[lightest] )); then
				lightest=$i
			fi
		done
		shard_filters[lightest]+=" $file"
		# `10#` because the cost is zero-padded to sort numerically, and bash reads a leading
		# zero as octal — `000090000` is not a number, it is an error about digit 9.
		shard_cost[lightest]=$(( shard_cost[lightest] + 10#${line%% *} ))
	done < <(printf '%s\n' "${weighted[@]}" | sort -rn)
}

if ! [[ "$SHARDS" =~ ^[0-9]+$ ]] || [[ "$SHARDS" -lt 1 ]]; then
	echo "TEST_SHARDS must be a positive integer (got '$SHARDS')" >&2
	echo >&2
	usage >&2
	exit 2
fi

_plan_the_shards

# `tools/test.sh --plan` prints the split and runs nothing. Worth having as a flag rather than as
# a comment: the failure this file has already had once was a *planning* bug that looked exactly
# like a working run, and the only cheap way to see it is to look at the plan itself.
if [[ $plan_only -eq 1 ]]; then
	for ((i = 0; i < SHARDS; i++)); do
		printf 'shard %d  ~%3ds  limit %4ds %s\n' "$i" "$(( shard_cost[i] / 1000 ))" "$(_limit_of "$i")" "${shard_filters[i]}"
	done
	exit 0
fi

# `--shard I/N` runs exactly the one shard a CI matrix leg was assigned, in this one process, and
# nothing else. It reuses the plan above rather than a separate code path, so a CI shard and a
# local sharded run always agree about which suite lands where. The filter list reaching
# run_one_process is never empty here in practice (N is chosen no larger than the suite count),
# but a shard with nothing assigned exits clean instead of silently falling through to "no
# filters", which run_tests.gd reads as "run everything" — the one way this flag could turn a
# single shard into a false green full build.
if [[ -n "$shard_index" ]]; then
	filters="${shard_filters[shard_index]}"
	if [[ -z "$filters" ]]; then
		echo "shard $(( shard_index + 1 ))/$SHARDS has no suites assigned (more shards than suites) — nothing to run"
		exit 0
	fi
	# The filters are file names and are meant to word-split.
	# shellcheck disable=SC2086
	run_one_process $filters
	exit $?
fi

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/nappy-test-shards.XXXXXX")" || exit 1

pids=()
for ((i = 0; i < SHARDS; i++)); do
	if [[ -z "${shard_filters[i]}" ]]; then
		continue
	fi
	# The filters are file names and are meant to word-split. `RUN_TIMEOUT_S` is what makes the
	# "produced no count -- it crashed or hung" branch below reachable: without it, a hung shard
	# blocks the `wait` loop forever and that branch is dead code with a comment claiming
	# otherwise. The subshell has traps and state of its own, so the TERM `on_exit` sends it ends
	# its engine and removes its folder.
	limit_s="$(_limit_of "$i")"
	# shellcheck disable=SC2086
	(
		work_dir=""
		install_traps
		RUN_TIMEOUT_S="$limit_s" run_one_process ${shard_filters[i]}
	) > "$work_dir/shard-$i.log" 2>&1 &
	pids+=("$i:$!")
done

status=0
for entry in "${pids[@]}"; do
	if ! wait "${entry#*:}"; then
		status=1
	fi
done

# ------------------------------------------------------------------ reporting ---

total_checks=0
total_failures=0
for ((i = 0; i < SHARDS; i++)); do
	log="$work_dir/shard-$i.log"
	[[ -f "$log" ]] || continue

	# The per-suite timings and any FAIL lines, exactly as a serial run prints them. The runner's
	# own "PARTIAL RUN" line is dropped here and only here: each shard is genuinely partial, and
	# the union of them is not, so repeating it would say the opposite of what is true.
	grep -E '^(-- |FAIL |LEAK |ORDER |REPLAY |pass [0-9]+/[0-9]+ \| )' "$log"

	# A shard can print a clean "N checks, 0 failures" line and still have carried an engine
	# error: `run_tests.gd` only counts failed check()/close_to() into that line, so Godot's own
	# ERROR:/SCRIPT ERROR/Parse Error never reaches it. Surface it here explicitly, or it is a line
	# this loop would otherwise drop on the floor along with every other non-timing, non-FAIL line.
	if grep -qE "SCRIPT ERROR|Parse Error|ERROR:" "$log"; then
		echo "shard $i printed an engine error -- its own check count does not see this. Offending lines:" >&2
		grep -E "SCRIPT ERROR|Parse Error|ERROR:" "$log" | sed 's/^/    /' >&2
		status=1
	fi

	# The same leak report run_one_process made into the shard's log, which only the lines above
	# are copied out of, so it is named here too.
	if report_exit_leaks "$log" "shard $i"; then
		status=1
	fi

	counted="$(grep -E '^[0-9]+ checks, [0-9]+ failures$' "$log" | tail -1)"
	if [[ -z "$counted" ]]; then
		# A shard that printed no count did not finish. A suite that fails to load is a named
		# `FAIL` line and a normal exit now (`run_tests.gd`'s loader guard), so a missing count
		# here means the process crashed outright, was killed at the shard timeout, or a suite
		# quit the tree (the runner prints a `QUIT` line naming it) -- which is why this is a
		# hard failure rather than a shard contributing zero.
		echo "shard $i produced no count — it crashed, hung, was killed at the timeout or at the log limit, or had a suite quit the tree. Its output:" >&2
		sed 's/^/    /' "$log" >&2
		status=1
		continue
	fi
	# What the shard's run said about a process it killed. A shard with no count has its whole log
	# printed above.
	grep -E '^tools/test\.sh: .* still held its output after ' "$log" >&2
	total_checks=$(( total_checks + ${counted%% *} ))
	failures_here="${counted#*, }"
	total_failures=$(( total_failures + ${failures_here%% *} ))
done

# `--record-costs` rewrites tests/suite_costs.txt from exactly the "-- suite  N ms" lines just
# printed above, across every shard log -- the same lines a developer reads off the screen, so
# the file can never record a number nobody's run actually produced. It asserts the row count
# against the suites on disk before overwriting anything, and leaves the old file alone if they
# don't match (a crashed shard is missing its rows, and a partial cost table is worse than a
# stale one).
if [[ $record_costs -eq 1 ]]; then
	# A failed run must not replace the previous table -- not from a crashed/hung shard (the
	# existing row-count check below), and not from an engine error or a genuine check() failure
	# either, both of which are already folded into $status and $total_failures above by the time
	# this runs. A stale table costs some shard balance; a table measured from a run that never
	# finished cleanly could record a suite's cost from a truncated run, or none at all for a
	# suite that never got to print its own "-- suite  N ms" line.
	if [[ $status -ne 0 || $total_failures -gt 0 ]]; then
		echo "tools/test.sh --record-costs: this run did not pass (see above) — not overwriting $COST_FILE" >&2
	else
		tmp_costs="$work_dir/suite_costs.new"
		{
			costs_header
			grep -hoE -- '-- test_[a-zA-Z0-9_]+\.gd +[0-9]+ ms' "$work_dir"/shard-*.log \
				| sed -E 's/^-- +//; s/ +ms$//' \
				| awk '{ printf "%s %s\n", $1, $2 }' \
				| LC_ALL=C sort -u
		} > "$tmp_costs"

		got="$(grep -cE '^test_.*\.gd [0-9]+$' "$tmp_costs")"
		want="$(find "$PROJECT_DIR/tests" -maxdepth 1 -name 'test_*.gd' | wc -l | tr -d ' ')"
		if [[ "$got" -ne "$want" ]]; then
			echo "tools/test.sh --record-costs: got $got suite lines, expected $want — not overwriting $COST_FILE" >&2
			status=1
		else
			mv "$tmp_costs" "$COST_FILE"
			echo "wrote $got suite costs to $COST_FILE"
		fi
	fi
fi

echo ""
echo "$total_checks checks, $total_failures failures (across $SHARDS shards)"
if (( total_failures > 0 )); then
	status=1
fi
exit $status
