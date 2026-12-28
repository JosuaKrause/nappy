# What a suite owes the runner, and what the runner does about it

Part of **verify**. Read it when a run fails in a way the one-line rules in `SKILL.md` do not
explain (a `LEAK` line, a `QUIT` line, a run with no closing line, a `SCRIPT ERROR` under a green
count, a log that passed its limit, a script that does not compile, a file `check.sh` says it
reverted), and before changing the runner or its fixtures.

## A suite leaves nothing changed

**After every suite the runner compares the shared state with what it was before, and fails the
suite that changed it** (`tests/shared_state.gd`): the tree's `paused`, `Engine.time_scale`,
`Engine.max_physics_steps_per_frame`, `Engine.physics_ticks_per_second`,
`OS.low_processor_usage_mode_sleep_usec` (the sleep a headless frame takes), `Input.mouse_mode`, the
nodes under the root and the runner, each `InputMap` action's events and deadzone, which actions
`Input` holds pressed, every autoload's variables, those of each `RefCounted` an autoload holds (one level deep, named
`<autoload>.<field>.<its field>`), the connections on its signals, and every `static var` under
`src/`, found by reading the sources. The failure line names
the field and its value before and after (`LEAK` is printed the moment it is found). A suite fixes a
leak by giving back what it took (a released action, a disconnected signal, a freed node, a fake
injected instead of a static patched); it is never retried and the runner does not clear it.
Exceptions are fields, never owners: `EXEMPT` in that file names each with its reason (memoised
statics); no owner is skipped, and no autoload is the run or an observer of it: each test is
handed a fresh run, and the run log and the visit counter are nodes `main` keeps under the boot's
sitting, freed with it, so a suite that reads what a boot logs hands it a recording fake
(`tests/recording_log.gd`, through `main.use_run_log()`). A new exemption needs a reason of that kind, not a convenience.

## When a suite errors

**An error inside a suite's own `run()` ends that suite and nothing else.** A runtime bug in the
suite's own test logic (a null call, say) prints `SCRIPT ERROR`, in a plain `run()` or in a
coroutine one after an `await`. The suite stops at the error and its remaining checks are skipped;
the runner goes on to the next suite and reports no failure for it. Only
`tools/test.sh`'s scan for `SCRIPT ERROR`, `Parse Error` and `ERROR:` makes the exit non-zero, so
a run read without that script's verdict can look green. Nothing hangs. The loader guard below
covers a suite that fails to load, not this path.

**A suite that quits the tree ends the whole process at the runner's next frame.** The exit is 0
and the runner's closing "N checks, M failures" line never prints, so every later suite of the
shard is dropped. The runner prints a `QUIT` line naming the suite that was running, and
`tools/test.sh` fails any run without the closing line (or with a look-alike before the last
timing line). `tests/runner_fixtures/quits_the_tree.gd` proves it, and a suite that drives code
which quits (as `RouteRig` does) uses a stand-in that does not (`tests/route_rig_no_quit.gd`).

**A failed check's `FAIL` line starts with the file name of the suite that was running** (`FAIL  test_run_flow.gd: message`, after a `[pass K/N] ` tag in a repeated run), so the list a sharded run prints at its end says which suite failed with no rerun. `tests/runner_fixtures/failing_check.gd` proves it, and CI's step "A failed check must name its suite" runs it.

**A suite that fails to parse is a named `FAIL` line and a normal exit, not a hang.** `_discover`
loads every suite before running any, but `load()` on a broken suite returns a `GDScript`
that `can_instantiate()` refuses, and `_ready()` checks that before calling `.new()`. A suite that
cannot load is recorded as a failure by name, the suites that did load still run, and the runner
reaches `quit()` non-zero either way. `tests/runner_fixtures/unparseable_suite.gd.src` is the
fixture that proves it — kept off its real `.gd` name because an unparseable `.gd` anywhere in
the tree can break the atlas bake's own engine boot when `.godot/`'s class-name cache is cold; see
that file's own header and the record `tools/decisions.sh M172` prints (a suite that fails to
parse fails the test run).

**A new suite that fails to load with "Warning treated as error" on its `run(t)` line is missing
the typed runner header**: **writing-tests**, "A suite is typed, and opens with the typed runner
header", gives the line.

**The way to see a genuine hang is to stop piping the run into `tail`** — `tail` prints nothing
until EOF, so a hung run and a silent one look identical. Redirect to a file and read it; the
message is usually on line four.

**`tools/test.sh runner_fixtures/unparseable_suite.gd` stages that fixture as a real `.gd` for the
one process and removes it on exit**, and CI requires that run to fail within seconds, so a
runner that hangs on a broken suite is a red check rather than a stuck job.

## An engine error is a failed run, whatever the checks say

**`tools/test.sh` exits non-zero when Godot's output carries `ERROR:`, `SCRIPT ERROR` or `Parse
Error`** — the words `check.sh` already fails a boot on — in a filtered, serial, single-shard or
locally sharded run alike, and shows the offending lines. Godot prints those and still exits 0,
and the runner counts only failed `check()` calls, so the exit code alone would pass them. So a
test that feeds the game bad input on purpose has to reach a code path that reports it by return
value: `JSON.new().parse()` rather than the static `JSON.parse_string()`, which prints.
`tests/runner_fixtures/engine_error.gd` raises one on purpose, runs only when named, and CI
requires it to go red.

## A log past its limit is stopped

**`tools/test.sh` kills a Godot process whose log passes 50 MB, removes the log, exits non-zero and
prints the first error lines** ("the log passed 50 MB: the run repeats an error"), in every kind of
run alike. An error raised every frame by a suite that waits for something which then never happens
repeats without end, and the copy of the output in `$TMPDIR` fills the volume, which stops
everything on the machine that writes there. The limit is far above what a working run prints; the
size is read every 0.2 s, so a log can pass it by what is written in that time.
`TEST_LOG_LIMIT_MB` replaces the limit. A measurement probe that means to
print more redirects its figures to a file of its own. `tests/runner_fixtures/prints_without_end.gd`
proves it, `child_prints_without_end.gd` proves it for a process the suite starts, CI's steps
"Endless fixture must be stopped at the log limit" and "A child that prints without end must be
killed with the run" run them, and `tools/test_cli_help.sh` holds each path (named suites,
`--serial`, a shard, the local shards) and a run stopped by TERM, INT or HUP, with a stand-in
engine.

**Ending a run ends every process of it, and removes its scratch**, on every way out: its `EXIT`
trap, which a signal reaches through `exit`, does both. What the engine started is found by two
things, without `setsid`, which macOS lacks: the processes below the engine in the process table
(`ps`), and those holding the FIFO the engine's output goes through (`/proc` on Linux, `lsof` on
macOS), which a child keeps in a session of its own and after its parent has gone. A process still
holding it 2 s after the engine has ended is killed. One that both redirects its output and
outlives an engine that ended by itself is found by neither. Nothing else is signalled.

## A script under `src/` that does not compile ends the run before any suite

**The runner loads every script under `src/` before the first suite, and ends the run with a
`FAIL` line for each that cannot be instantiated**, those that only depend on a broken one among
them. A suite run on such code gets `null` where a class should be, and one that waits for the
thing to do something waits for ever while an error prints every frame. CI's step "A script that
does not compile must end the run before any suite" writes such a script and requires it.

## A leak at exit is a failed run, whatever the checks say

**`tools/test.sh` exits non-zero when Godot's output carries one of the engine's shutdown leak
reports** (a line starting `WARNING:` or `ERROR:` that says `leaked`, `still in use at exit` or
`exist at exit`: a RID never freed, ObjectDB instances, a resource or an allocator page still held),
in every kind of run alike, and prints the lines. The engine prints them after the runner's closing
line and exits 0, so the closing line and the check count never see them. The engine names no suite
(the report comes once, as the process ends), so `tools/test.sh` names the suites the process ran, from
their timing lines, and the one that leaked is found by running them alone or by halves. A leak is a
retain bug in a suite or in the code it drives, and is fixed there: a node a test builds is freed, an
RID it opens is released, an untyped `Array` is not handed to an `Array[T]` parameter. There is no
allow-list. `tests/runner_fixtures/leaks_at_exit.gd` opens a rendering-server item and never frees
it, runs only when named, and CI requires it to go red.

## The import pass runs through `godot_import`

**`--import` starts the editor headless, and the editor re-saves the text files that are open in the
player's script editor with their indentation converted to the player's setting (tabs).** The tabs come
from `.godot/editor/editor_layout.cfg`, which only a checkout whose editor was used has. `godot_import`
(`tools/lib_godot_import.sh`) runs the pass with an editor-settings directory of its own that turns
`convert_indent_on_save` off. `tools/check.sh`, `test.sh`, `cost-table.sh`, `bake-atlases.sh` and
`field_to_method.py` all import through it, and `tools/test_cli_help.sh` fails a tool that names
`--import` anywhere else. `tools/export-web.sh` stamps `project.godot` with the build's version and commit
for the export's duration and puts it back from a copy on every exit. The cause and its reproduction are in
the record `tools/decisions.sh crisp-newt`.

## A scratch Godot project has a main scene or runs a script

**A scratch project an agent runs always names a main scene (`application/run/main_scene`), or its probe
runs a script with `--script`.** On macOS a project with neither opens a "no main scene defined" alert
window on the player's screen, even under `--headless`. A probe that only needs the engine's parser or
class cache uses `--script` (as `tools/bake-atlases.sh` does) or hands the engine a scene by path (as
`tools/field_to_method.py` does).
