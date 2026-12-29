#!/usr/bin/env bash
# Runs tools/test.sh on every fixture it must fail the gate on, rather than pass or hang, and checks
# that it fails each for the right reason. CI's `game` job and tools/ci-local.sh both run it, one
# after the other and never beside another run in the same checkout: the last case writes a script
# that does not compile under src/ for its own run and removes it again.
#
#   tools/test_runner_fixtures.sh
#
# Needs a Godot (GODOT, or the machine's own by tools/lib_platform.sh) and `timeout` (coreutils;
# `gtimeout` on macOS). Bash 3.2-safe, like the rest of tools/ -- see tools/lint.sh's own header.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

usage() {
    cat <<'USAGE'
usage: tools/test_runner_fixtures.sh [--help|-h]

Runs tools/test.sh on each fixture under tests/runner_fixtures/ that must fail the gate, and on a
script that does not compile, and fails if one passes, hangs or fails for another reason. It writes
one file under src/ for its own run and removes it, so nothing else may run in this checkout
meanwhile. Takes no other argument.
USAGE
}
case "${1:-}" in
    -h|--help) usage; exit 0 ;;
    "") ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
esac

cd "$root" || exit 1
if ! command -v timeout >/dev/null 2>&1; then
    command -v gtimeout >/dev/null 2>&1 || { echo "timeout not found (on macOS: brew install coreutils)" >&2; exit 1; }
    timeout() { gtimeout "$@"; }
fi

broken="src/zz_does_not_compile.gd"
logs="$(mktemp -d "${TMPDIR:-/tmp}/nappy-runner-fixtures.XXXXXX")" || exit 1
trap 'rm -rf "$logs"; rm -f "$broken" "$broken.uid"' EXIT

# tests/runner_fixtures/engine_error.gd emits one push_error() sentinel while its own
# check() still passes -- proof that tools/test.sh's classifier refuses a Godot engine
# diagnostic even when the runner's own checks/failures count says the run was clean. A
# regression back to trusting Godot's exit code alone would pass this suite green.
# Engine-error fixture must fail the gate.
engine_error() {
    local status
    ./tools/test.sh runner_fixtures/engine_error.gd \
      > "$logs/engine_error_fixture.log" 2>&1
    status=$?
    cat "$logs/engine_error_fixture.log"
    if [[ $status -eq 0 ]]; then
      echo "FAILED: runner_fixtures/engine_error.gd exited 0 -- the classifier let an engine error through" >&2
      return 1
    fi
    if ! grep -qF "M164 sentinel" "$logs/engine_error_fixture.log"; then
      echo "FAILED: the sentinel never printed -- the fixture did not actually run" >&2
      return 1
    fi
    if ! grep -qE '^[0-9]+ checks, [0-9]+ failures$' "$logs/engine_error_fixture.log"; then
      echo "FAILED: the normal runner summary line never printed" >&2
      return 1
    fi
    echo "OK: the fixture failed the gate as required"
}

# tests/runner_fixtures/quits_the_tree.gd quits the SceneTree after its suite; the runner lets
# a frame pass, so the process exits 0 without the closing "N checks, M failures" line. The
# gate must fail that run rather than pass a shard that silently dropped its later suites.
# Quitting-suite fixture must fail the gate.
quits_the_tree() {
    local status
    ./tools/test.sh runner_fixtures/quits_the_tree.gd \
      > "$logs/quits_fixture.log" 2>&1
    status=$?
    cat "$logs/quits_fixture.log"
    if [[ $status -eq 0 ]]; then
      echo "FAILED: runner_fixtures/quits_the_tree.gd exited 0 -- a silent quit passed the gate" >&2
      return 1
    fi
    if ! grep -qF "did not finish cleanly" "$logs/quits_fixture.log"; then
      echo "FAILED: the missing-summary message never printed" >&2
      return 1
    fi
    if ! grep -qF "M-quit sentinel" "$logs/quits_fixture.log"; then
      echo "FAILED: the sentinel never printed -- the fixture did not actually run" >&2
      return 1
    fi
    if ! grep -qF "QUIT  the tree went away while quits_the_tree.gd was running" "$logs/quits_fixture.log"; then
      echo "FAILED: the runner did not name the suite that quit the tree" >&2
      return 1
    fi
    if grep -qE "SCRIPT ERROR|Parse Error|ERROR:" "$logs/quits_fixture.log"; then
      echo "FAILED: an engine error is in the log -- the gate failed for the wrong reason" >&2
      return 1
    fi
    echo "OK: the quitting fixture failed the gate as required"
}

# tests/runner_fixtures/leaks_at_exit.gd opens a rendering-server item and never frees it; the
# engine prints `WARNING: 1 RID of type "CanvasItem" was leaked.` as the process ends, after the
# runner's closing line, and exits 0 over it. The gate must fail that run and print the line.
# Leaking fixture must fail the gate.
leaks_at_exit() {
    local status
    ./tools/test.sh runner_fixtures/leaks_at_exit.gd \
      > "$logs/leak_fixture.log" 2>&1
    status=$?
    cat "$logs/leak_fixture.log"
    if [[ $status -eq 0 ]]; then
      echo "FAILED: runner_fixtures/leaks_at_exit.gd exited 0 -- a leak at exit passed the gate" >&2
      return 1
    fi
    if ! grep -qE '^[0-9]+ checks, 0 failures$' "$logs/leak_fixture.log"; then
      echo "FAILED: the runner's own count was not clean -- the gate failed for the wrong reason" >&2
      return 1
    fi
    if ! grep -qF "the engine reported a leak at exit" "$logs/leak_fixture.log" \
        || ! grep -qE '^    WARNING: .*leaked' "$logs/leak_fixture.log"; then
      echo "FAILED: the gate did not name the engine's leak line" >&2
      return 1
    fi
    if grep -qE "SCRIPT ERROR|Parse Error|ERROR:" "$logs/leak_fixture.log"; then
      echo "FAILED: an engine error is in the log -- the gate failed for the wrong reason" >&2
      return 1
    fi
    echo "OK: the leaking fixture failed the gate as required"
}

# tests/runner_fixtures/unparseable_suite.gd.src holds a fixture whose GDScript text does
# not parse -- kept off its real .gd name because an unparseable .gd anywhere in the tree
# can break the atlas bake's own engine boot when the class-name cache is cold (see the
# fixture's own header, and M172 in docs/DECISIONS.md). tools/test.sh stages it to its real
# path only for this one process and removes the staged copy when the process ends. Before
# M172, a suite `run_tests.gd` could not load aborted `_ready()` before `quit()`, so the
# process idled forever instead of failing -- `timeout 30` is a safety net for that
# regression, not the expected path: a fixed runner reports the load failure and exits in
# a few seconds, and 30s stays well clear of that without waiting anywhere near the job's
# own 15-minute timeout. Exit code 124 is `timeout`'s own for "killed after the limit", so
# it is checked for and excluded from "non-zero" below, or a hang would read as the fixture
# doing its job instead of as the regression it is.
# Unparseable suite must fail the gate, not hang it.
unparseable_suite() {
    local status
    timeout 30 ./tools/test.sh runner_fixtures/unparseable_suite.gd \
      > "$logs/unparseable_fixture.log" 2>&1
    status=$?
    cat "$logs/unparseable_fixture.log"
    if [[ $status -eq 124 ]]; then
      echo "FAILED: runner_fixtures/unparseable_suite.gd timed out -- the runner hung instead of failing" >&2
      return 1
    fi
    if [[ $status -eq 0 ]]; then
      echo "FAILED: runner_fixtures/unparseable_suite.gd exited 0 -- a load failure did not fail the gate" >&2
      return 1
    fi
    if ! grep -qF "unparseable_suite.gd" "$logs/unparseable_fixture.log"; then
      echo "FAILED: the fixture's name never printed -- the load failure was not reported by name" >&2
      return 1
    fi
    if ! grep -qE '^[0-9]+ checks, [0-9]+ failures$' "$logs/unparseable_fixture.log"; then
      echo "FAILED: the normal runner summary line never printed" >&2
      return 1
    fi
    echo "OK: the fixture failed the gate fast, by name, with a summary line"
}

# tests/runner_fixtures/failing_check.gd fails one check on purpose: the FAIL line the runner
# prints names the suite whose check it was, which is all a sharded run's end-of-run list of
# failures has to say which suite failed.
# A failed check must name its suite.
failing_check() {
    local status
    ./tools/test.sh runner_fixtures/failing_check.gd \
      > "$logs/failing_check_fixture.log" 2>&1
    status=$?
    cat "$logs/failing_check_fixture.log"
    if [[ $status -eq 0 ]]; then
      echo "FAILED: runner_fixtures/failing_check.gd exited 0 -- a failed check passed the gate" >&2
      return 1
    fi
    if ! grep -qE '^FAIL  failing_check\.gd: ' "$logs/failing_check_fixture.log"; then
      echo "FAILED: the FAIL line does not name the suite whose check failed" >&2
      return 1
    fi
    echo "OK: the failed check was reported beside its suite's name"
}

# tests/runner_fixtures/prints_without_end.gd prints one line far past the log limit and then
# only waits, as a run that repeats an error every frame does. tools/test.sh must kill it at
# the limit, set to 1 MB here, and say so; a runner that does not hangs until `timeout`.
# Endless fixture must be stopped at the log limit.
prints_without_end() {
    local status
    TEST_LOG_LIMIT_MB=1 timeout 60 ./tools/test.sh runner_fixtures/prints_without_end.gd \
      > "$logs/endless_fixture.log" 2>&1
    status=$?
    tail -n 25 "$logs/endless_fixture.log"
    if [[ $status -eq 124 ]]; then
      echo "FAILED: runner_fixtures/prints_without_end.gd ran until timeout -- the log limit did not stop it" >&2
      return 1
    fi
    if [[ $status -eq 0 ]]; then
      echo "FAILED: runner_fixtures/prints_without_end.gd exited 0 -- a log past the limit passed the gate" >&2
      return 1
    fi
    if ! grep -qF "the log passed 1 MB: the run repeats an error" "$logs/endless_fixture.log"; then
      echo "FAILED: the gate did not name the log limit" >&2
      return 1
    fi
    echo "OK: the endless fixture was stopped at the limit"
}

# tests/runner_fixtures/child_prints_without_end.gd starts a child, as a suite that launches
# the game does, and the child prints past the log limit while the suite waits. tools/test.sh
# must stop the run and leave no child behind.
# A child that prints without end must be killed with the run.
child_prints_without_end() {
    local status
    TEST_LOG_LIMIT_MB=1 timeout 60 ./tools/test.sh runner_fixtures/child_prints_without_end.gd \
      > "$logs/endless_child.log" 2>&1
    status=$?
    tail -n 25 "$logs/endless_child.log"
    if [[ $status -eq 124 || $status -eq 0 ]]; then
      echo "FAILED: a run with an endlessly printing child ended with status $status" >&2
      return 1
    fi
    if ! grep -qF "the log passed 1 MB: the run repeats an error" "$logs/endless_child.log"; then
      echo "FAILED: the gate did not name the log limit" >&2
      return 1
    fi
    if ! grep -qF "child_prints_without_end sentinel" "$logs/endless_child.log"; then
      echo "FAILED: the child never printed -- the fixture did not actually run" >&2
      return 1
    fi
    sleep 1
    if pgrep -af "child_prints_without_end sentinel"; then
      echo "FAILED: the child is still running" >&2
      return 1
    fi
    echo "OK: the run was stopped at the limit and its child with it"
}

# A script under src/ that does not compile leaves `null` where a suite expects an object, and
# a suite waiting on it waits for ever. The runner loads every script before any suite and
# ends the run there. The script is written for this step alone and removed again.
# A script that does not compile must end the run before any suite.
not_compiling() {
    local status
    printf 'extends RefCounted\n\nfunc broken() -> void:\n\tno_such_function()\n' > "$broken"
    timeout 120 ./tools/test.sh test_quit_option.gd > "$logs/not_compiling_fixture.log" 2>&1
    status=$?
    rm -f "$broken" "$broken.uid"
    cat "$logs/not_compiling_fixture.log"
    if [[ $status -eq 124 || $status -eq 0 ]]; then
      echo "FAILED: a script that does not compile ended the run with status $status" >&2
      return 1
    fi
    if ! grep -qF "res://src/zz_does_not_compile.gd does not compile, so no suite was run" "$logs/not_compiling_fixture.log"; then
      echo "FAILED: the runner did not name the script that does not compile" >&2
      return 1
    fi
    if grep -qE '^-- test_' "$logs/not_compiling_fixture.log"; then
      echo "FAILED: a suite ran on code that does not compile" >&2
      return 1
    fi
    echo "OK: the run ended before any suite, naming the script"
}

failed=0
for fixture in engine_error quits_the_tree leaks_at_exit unparseable_suite failing_check \
        prints_without_end child_prints_without_end not_compiling; do
    echo "== $fixture"
    "$fixture" || failed=1
done
exit "$failed"
