---
name: verify
description: How to verify a change in this project — the verification commands, experiment evidence retention, what each check cannot see, the dev flags that make a screenshot worth taking, and what a suite owes the runner. Load this BEFORE committing anything, running or changing a test, or collecting experiment evidence.
---

# Verification

- **Before committing: `./tools/check.sh`, `./tools/test.sh <the suites your change touches>`, `./tools/lint.sh` for a governed doc, `./tools/pycheck.sh` for `tools/*.py`.**
- **Before a pull request is handed over: `tools/ci-local.sh`, as far as "What runs where" says.** GitHub's
  run comes last, on the merge result, when the pull request is landed; no push starts one.
- **Headless unless the picture is the question**, and an agent's game run always carries a dev flag or `--no-save`.
- **A green suite says nothing about a run, the page or the picture**: play a minute and read the log back, open the screenshot.
- **A time a test reports is read from CI's run of the pull request, not a local one; a test-time optimization is compared locally while written and proven by CI's timings.**
- **Evidence about anything that moves is a burst, not a still.**
- **A suite leaves the shared state as it found it and never quits the tree, and an engine error or a leak at exit fails the run.**
- **A check that compares a doc with the code is a `tools/` script in CI's `gates` job**, never an assertion in a suite.
- **Evidence a doc points at is committed under `docs/evidence/`, and kept small: the format and size of a new picture or clip, and the cap of every file, are session-captures'.**

## Headless unless a window is the only way

**`check.sh` and `test.sh` already pass `--headless`, and nothing may take that away.**
`shot.sh` and `run.sh` are the two that open a window, and they are the exception you have to
earn: run one only when the thing being checked *is what the screen looks like*, and take the
smallest number of them that answers the question. A window opens on the player's screen and loses
focus the moment they do something else (woolly-finch 1), and a windowed run is bounded, never
free: it is slower than a headless check by however long Godot takes to boot a window and draw a
frame.

So: **never reach for a windowed run to check something a headless one can answer.** A rig that
prints numbers, an assertion in a suite, or a `check.sh` boot beats a screenshot for anything that
is not a picture. When a picture genuinely is the question, take it once with everything you need
already in the flags rather than iterating live.

**An agent's run always carries a dev flag or `--no-save`.** The main checkout's runs and the
player's own use the shared `Nappy` `user://` folder, and an agent worktree's runs use the `Nappy-agent-<worktree>`
folder its git-ignored `override.cfg` names, which `tools/agent-setup.sh` writes
(`.claude/skills/orchestrating/references/worktrees-and-disk.md`); a checkout with no `override.cfg`
(made any other way, or made before the file existed and not yet given one with
`tools/agent-setup.sh --user-dir`) reaches the player's save with any game an agent starts.
`GameSave._uses_save()` already refuses a headless run and any run carrying a dev flag; `--no-save`
is what a flagless `tools/run.sh` session needs to say the same thing.

**A screenshot needs a display server, though not a visible window, and a run without one says so
and exits** (`[AutoScreenshot] nothing to photograph: this run is headless`). A missing screenshot
from an agent is a missing check, never evidence that the change is wrong. **Several rigs may run
at once**, windowed or headless, from different worktrees.

`references/windowed-capture.md` has the rest; read it before planning a capture and when one
fails. It says why a rig's window cannot hang, how a covered window is still photographed, what a
movie needs on top, and which failure each closing line of a failed capture names.

---

Run these before committing. They are fast and they each catch a different class of bug.

```sh
./tools/check.sh              # imports, boots the project, fails on any script error
./tools/test.sh crowd events  # just the suites your change touches, in seconds
./tools/lint.sh               # the governed docs, if you moved one
./tools/pycheck.sh            # ruff, mypy and the unit tests for tools/*.py, if you touched one
./tools/shot.sh out.webp 3    # renders 3 seconds of real gameplay to a WebP (--png: a PNG)
./tools/telemetry.sh          # what the last run actually did, in order
```

**A suite name is a substring of the file name, so it runs the suite's siblings too**:
`./tools/test.sh test_event_manager` also runs `test_event_manager_fire.gd` and
`test_event_manager_units.gd`. Name the file with its `.gd` (`test_event_manager.gd`) to run that suite
alone, and compare check counts only between runs of the same suites.

## What runs where

**A builder verifies on their own machine; GitHub's run of a branch is asked for once the pull request
is ready to be merged, to see whether something was missed; `main` runs everything at every commit**
(snowy-elk). `tools/ci-local.sh` runs what CI runs, by CI's own job names (`--only`: `gates`, `hooks`, `rust`, `page`,
`cost-table`, `game`, `shards`, `browser`), and ends with what it did not run. **Name that run and what it left out in the pull request's description**: it is what a
reviewer reads in place of CI.

**Which of it a builder runs before handing over** goes by how long it takes: everything takes well over
a quarter of an hour on the machine the builders share (the record snowy-elk has the figures). So:

- **A change to the game:** `tools/ci-local.sh --only gates,hooks,cost-table,game`, and with `./tools/test.sh <names>`
  the suites the change touches and their neighbors: those of the modules that call what it changed.
  `PARTIAL RUN` is the expected state of such a run, not a failure to apologize for.
- **Everything, `tools/ci-local.sh`, where the change reaches what every suite loads:** the runner and
  its rigs (`tests/run_tests.gd`, `tests/shared_state.gd`, `tools/test.sh`), an autoload, `Tuning`, the
  generation of the city, the engine's version or `project.godot`.
- **Only the parts that read it, where nothing the game loads changed** (a tool, a skill, a doc):
  `--only gates,hooks`, and `cost-table` or `game` where the script changed is one they run.
- **A change that moves where anything is at a given moment** (her pace, the camera, the crowd, a
  vehicle's size or arrival, what stands on a sidewalk or in a park, a scene recipe or what plays it):
  `tools/scene-recipes.sh` too. No suite and no CI job plays a full or bounded scene to its end, the
  trailer's scenes among them, so this run is what holds their checks.
- **A change to the game in Rust:** `tools/game.sh check`, which the part `rust` runs too, with
  `--only gates,hooks,rust` where the pull request carries more than `game/` ("The game in Rust").
- **A change to what the new game's page does in a browser** (the shell, the root's page, `index.html`, what the
  page fetches): `tools/ci-local.sh --only page` too, which needs a Chrome (`--browser PATH`).

A run that came back red at GitHub is reproduced here, by the `REPLAY` line below, not by pushing to ask
a question.

**Every CI shard runs in a shuffled order, and a local run can too.** `tools/test.sh --shuffle SEED`
runs the chosen suites in an order drawn from SEED (a whole number): the same seed and the same
suites give the same order, and the runner prints `ORDER` (the seed and the order) and `REPLAY`
(a command that runs those suites in that order) before anything runs. `--repeat N` runs the
chosen suites N times in one process, each pass in its own order when `--shuffle` is given, and a
failure names its pass (`[pass 2/3] ...`); a repeated run's timings print as `pass K/N | suite  T ms`,
which the cost readers do not match, and `--record-costs` refuses `--repeat`. Both go with every
mode and change no shard plan: which suites a shard runs is the cost table's, only the order inside
its process is the seed's. CI's shards use the run's id as the seed and `tools/ci-local.sh` a new one each
time, so an order dependence between two suites shows before it reaches `main`: **a shard that fails in CI is replayed by copying the `REPLAY`
line out of that shard's log** (it names the suites in the order they ran and needs no cost table),
or with `TEST_SUITE_COSTS=<the plan job's table> tools/test.sh --shard I/12 --shuffle <run id>`, the
line the shard's log prints first. An order-dependent failure is fixed in its own pull request, not
by pinning the order. `--repeat 2 --shuffle N` on a few suites is the cheap way to look for a leak
between passes (a `static var`, an autoload field) before CI does.

## The game in Rust

**The new game is played with `tools/game.sh serve` and photographed with `tools/game.sh shot`**, as
`run.sh` and `shot.sh` do the old one; `tools/game.sh burst` keeps a folder of pictures for `tools/clip.sh`. All take
the old flags and turn them into words of the page's
address. `shot` and `burst` open no window: a headless Chrome plays the page (it needs Chrome and Node) and is stepped
from outside, so a picture is of an exact step, counted from when she can walk, and the same words give the same
picture however busy or slow the machine is. `--walk` holds the page's keys, so a
bearing is one of eight, and `--press pause 2` or `--press key:r 3.5` presses one. `--force` stages an event and `--start-escape [word]` opens the escape, as on
the old game. A flag the new page does not act on yet (`--spawn`, `--follow`, `--flee`,
`--ending` among them) is refused by name.

**The two games are laid side by side with `tools/shot.sh --exact` and `tools/game.sh shot --png`**, at the same seconds,
flags and `RESOLUTION`. The old game's movie (`tools/record.sh`) is no yardstick for it: its camera trails her by 12 px
more than in a window. For `--spawn`, take the tile of the `start` line in the old run's log to the new page as
`tile=X,Y`. On a screen wider than 16:9 the old picture leaves out the black bars, which the new one has.

**`tools/game.sh check` is the whole local check of `game/`**, and the commands that start
Godot say nothing about it, since Godot does not read that folder. `check <part>` is a part's own,
takes seconds and is green before the part is handed in; `tools/game.sh --help` lists the rest. GitHub's
job `rust` runs the same `check`, and `tools/test_game.sh`, which plants one break of each kind and has
the check name it. So a red one is reproduced here with the same command.

- **A comparison with a recording is made on the builders' Linux, not at GitHub**: the old game's
  sines are those of the system's own library, whose last bits differ from version to version. The
  report names each comparison and its outcome.
- **Name in the report what was not compared**: a moment no recording has, a branch no test reaches.
- **What it cannot see.** Tests run natively and unoptimized: an overflow stops them and passes
  silently on the page, and a fetch, a key, the store and WebGL are only on the page. Equal to the bit
  says nothing about how it feels, nor about the speed on a phone, which is measured in a release
  build on the phone.
- **The page is built and played by CI's job `page`** (`.github/actions/new-page`, which the deploy runs before it
  keeps `rc/next/`), since `check` runs no browser: "The new game's page" below says what it holds.
- **Two pictures are compared only when the browser drew both by software**, since a graphics card's
  pixels differ from the next one's.
- **A change to a contract is checked over the whole workspace**, `tools/game.sh check` with no name.

## The new game's page

**CI's job `page` builds the page the way the deploy does and plays it in the runner's Chrome.** It runs on every
push to `main` and on a pull request whose tests were asked for that changes `game/`, `art/`, `assets/` or what the job
is made of (`tools/ci_classify.py`, `skips_new_page`; a Markdown file counts for nothing). `tools/ci-local.sh --only
page` runs the same here, and each failure is a sentence that says what a player would see, with pictures kept only then.

**It holds** (`game/crates/the-game/page/try.mjs`): the page starts; what is downloaded before she can walk stays under
the bound, `MOST_BYTES_UNTIL_SHE_WALKS` in that script, which the pull request that makes the page larger raises and
says why; no file the page asks for is missing; the title stands; a day is begun by a key and, on a touchscreen, by a
tap; the street scrolls under her as the arrow keys are held and after a tap on it; Escape and the pause button stop
the world and both ways of going on start it again; the browser reports no error and the page's log holds no fault.
`game/crates/the-game/page/kept.mjs` then closes the page and opens it again: the run is there and a day left in the
middle costs its nerve, a private window and a browser that keeps nothing cost no play, the old game's save stays as it
is and nothing is sent. Then the shell's own check (`game/crates/shell/page/check.mjs`) plays the try-out page.

**It does not hold:** anything of a day past its first seconds (no loss, no evening, no second day), sound, how it looks (it tells that the picture moved, stood or dimmed, never what is in it), speed or memory on a
phone, another browser than Chrome, a graphics card (the processor draws), or a sheet that nothing asks for in those
seconds. Its bound is on bytes and says nothing of how long a phone takes with them.

**On a push to `main` a failure of `page` does not fail `test`**, since the deploy publishes nothing without `test` and
the game that is played must not wait for the new one: the run is red, `test` warns, and the deploy tries the page
itself. On a pull request it fails `test`. The deploy only says a page that is over the bound.

**Where the deploy's own page fails, `rc/next/` keeps the last page that passed**, since the player plays there: each
one that passes is saved in the workflow's cache under its build's name, the deploy lays out the newest and its summary
says which build that is. With none kept (no page has passed yet, or GitHub dropped the cache) `rc/next/` is left out.

## What `test` means on each kind of pull request

**What a green `test` says depends on the files the pull request changes**, sorted by
`tools/ci_classify.py` in CI's first job, never by the title. There is none until the tests were asked
for on the head as it stands. The new game's page is built and played on any of these kinds that changes what it is made
from ("The new game's page"):

- **On a pull request that touches `src/` or `tests/`, or anything that is neither documentation nor
  the game in Rust**: every check ran and passed — the repository's consistency checks, the check of
  the game in Rust and every test of the Godot game.
- **On a pull request that changes `game/`, `tools/game.sh` and its own scripts, and documents at most**:
  every consistency check and the check of the game in Rust ran and passed, and the Godot game's
  tests were skipped, since nothing they read changed. `game/.gdignore` is no such file: it keeps Godot
  out of the folder, so a change to it runs everything.
- **On a docs-only pull request** — every file Markdown or under `docs/`, none under `src/` or
  `tests/`, none of `docs/TELEMETRY.md` or `docs/COSTS.md`, which the game's
  own checks read, and no `.gdignore`, which decides whether Godot imports `docs/` at all: every
  consistency check and the check of the game in Rust ran and passed, and the Godot game's tests were
  skipped (bouncy-heron 20), since
  nothing they read changed. A pull request touching `src/` or `tests/` is never docs-only, so it
  never skips them.
- **On a queue update** — every file under `docs/todo/`, `docs/review/` or `docs/playtests/`: as
  docs-only, plus the queue update's mechanical checks.

**The two kinds of check are told apart by what a check is about, not by how long it takes.** A
test of the Godot game — the boot check, the two runner fixtures `tools/test.sh` must fail on, the full
suite in shards, and the browser check, which exports the release build and plays it in Chrome —
is skipped where only documents and the game in Rust change. The job `rust` runs on every
one whose tests are asked for, and so does a check that the repository agrees with itself, Godot or not: the doc lint, the CLI help test, the hook tests, the
agent-role test, the Python gate, the telemetry table's check (`tools/ci_telemetry_kinds.py`), the
cost table's check (`tools/cost-table.sh --check`, which builds with the pinned Rust), and the pull
request's own checks, which read its files and its description:

- no file it adds is a handoff file (`tools/ci_no_handoff.py`);
- every inbox note it names on a `Filed from #N` line is the player's and is copied word for word
  into a playtest file it adds (`tools/ci_transcription.py`);
- on a pull request touching code, it resolves a queue item and files a record, or says `No queue
  item: <reason>` (`tools/ci_code_pr_queue.py`);
- on a queue update, it rewrites no playtest and deletes nothing open unaccounted for
  (`tools/ci_queue_update.py`);
- on a pull request touching `src/`, `tests/`, `tools/` or `game/`, its description answers the
  architecture questions or says `No new piece or dependency: <what>` (`tools/ci_pr_questions.py`);
- a deleted item with a section `## What the player said of it` leaves every sentence quoted there in a
  record the pull request adds or changes, with something said beside it, or in such a section of an
  item it adds or changes (`tools/ci_model_items.py`).

**A new check that compares a doc with the code goes where a docs-only pull request runs it** — a
`tools/` script in CI's `gates` job, not an assertion inside a suite, which a docs-only pull
request never runs.

## What each one cannot see

**A time a test reports is read from CI's run of the pull request, never from a local one, bar
the optimization case below** (inbox #1307 in grassy-trout): a suite's duration, a case's own time, a check that
holds how fast something ran. CI is where a time matters, and a local run's time is information,
which a report or a review does not list as a failure. **The rule is about tests, which are what
CI measures** (inbox #1307 in grassy-trout): while an optimization of a test's time (a suite's duration, the speed
of the test run itself) is being written, its versions are compared locally and in quick
succession, since CI's cycle is too slow for that, and the proof that it works is CI's timings,
which are more reliable than a local machine's; `tools/request-ci.sh` gets such a run before the pull
request lands, and a builder reads the times from the shard logs of that
run (`gh run view <run id> --log`), where the runner prints one
`-- test_<suite>.gd  N ms` line per suite. A measurement of the game (a probe of the dawn's
time, the crowd tick, a frame profile) is outside the rule and is measured as its brief says, with the machine's load read beside it (`references/windowed-capture.md`, "A measurement is read with the machine's load").

**Proposed:** a check of how fast something ran asserts its bound only where `CI=true` (GitHub
Actions sets it) and prints the time as an information line otherwise (see "Proposed, not asked
for"). The timed cases of `tools/test_rules_hooks.sh`, `tools/test_codex_hooks.py` and
`tools/test_agent_identity.py` do. A timeout that stops a hang still fails a local run, and so does
`tools/test_cli_help.sh`'s wait_or_kill bound, which checks that a wait ends, not how fast a
thing ran.

**A green `test.sh` says nothing about whether a *run* behaves.** Every run writes an ordered trace;
if you changed anything the player experiences, **play a minute of it and read the log back**.
Defects found only that way include a `run` entry claiming a six-hundred-pixel event was "in reach",
and a meter breakdown reading `crowd 0.0, events 0.0` while the meter climbed, because the player
was doing it to herself with the run button and nothing said so.

**A green suite says nothing about whether the old game's page starts.** The suite and `check.sh` run
headless, so they never meet the browser's keyboard events, its IndexedDB save or the Wasm runtime
the custom template builds. CI's `browser` job exports the release build the way the deploy does
(`.github/actions/web-browser-check`, which both run) and runs
`tools/web-template/browser-check.mjs` on it — the title, keyboard play, a day save and its reload,
day 2, days 8 and 14 booted by query, and the escape interior — so a commit that passes every
shard but cannot start a day on the page fails `test`, and the tag ruleset refuses to release it.
It cannot hear audio, plays no day at full length (day 1 is won through ordinary input from a
nearly settled baby, which reaches the summary and day 2, and days 8 and 14 are booted by query
rather than reached), and judges no picture: its screenshots, kept with `result.json` as the job's
artifact when it does not pass, are evidence somebody has to open.

**A green `check.sh` says nothing about whether the game looks right** — a headless run calls
`_draw()` and emits `draw` like any other, but its dummy renderer makes no pixels. Real bugs found
only by opening a screenshot: building extrusions overhanging every sidewalk, zebra crossings
rendering as visual static, a fire always spawning against the map wall.

**Where a run cannot be played, walk a rig and read the meter.** A throwaway `tests/test_zz_*.gd`
that prints numbers and is deleted before committing is the headless stand-in for the minute of
play, and the numbers it prints are how a balance constant gets **set** rather than derived. It is
the only thing that catches a pedestrian being ploughed along the pavement in permanent contact, or
a contact radius that leaves **no line to walk** on a two-tile pavement.

**A probe worth running again is parked in `tests/probes/`, not deleted and not left as a suite.**
The runner only discovers the top of `tests/`, so nothing there runs in the full suite or in CI;
it runs when named by path — `tools/test.sh probes/m64_density.gd` — and *measure it again
afterwards* then means running the same thing rather than reinventing it. Never park one on a
branch: a branch is invisible from the tree, and `git branch` should only ever answer *is there
work that is not on `main`*.

**A hand-built rig object can pass vacuously, three known ways.** A bare `Stroller.new()`'s
`move_and_slide()` moves it by the physics delta, which is 0 until a physics frame has run and one
tick after — assert on `velocity`, not on position.
Its baby lookup is by child name, so a test's `Baby.new()` needs `name = "Baby"` set explicitly or
the awake query silently answers its no-baby default. And hand-built nodes want explicit `.free()`
calls, or the engine reports leaked instances at exit and the run fails.

**A rig that steps the parts is not running the whole, and the gap is silent both ways.** When a rig
drives a subsystem by hand, ask what the engine was doing around it — and if the answer is "keeping
something bounded", the rig is not slow, it is wrong.

## What evidence is checked in

**Every log, telemetry map or screenshot a doc points at gets copied into `docs/evidence/` in the
same commit as the sentence that points at it, and experimental evidence is compact by default.**
`references/evidence.md` says which artifacts of a playtest or a rig run are kept, what the
folder's README records and what an experiment checks in beside its conclusion; read it before
committing anything under `docs/evidence/`. In an agent's sparse worktree a new evidence file is
committed with `git add --sparse <path>`.

## Dev flags

**A screenshot of a standing player is a screenshot of almost nothing**, since the crowd and the
events are built around her while she is going somewhere: a capture walks (`--walk`), and from the
doorstep north only climbs her front step to the door. **Evidence about anything that moves is a burst, not a
screenshot** (`--press snapshot_burst <seconds>`; PLAYTEST-56; woolly-finch 16), and **any capture
whose timing is hard to hit adds `--invincible`** (woolly-finch 17), unless it is meant to show a
cost or a loss. `references/dev-flags.md` has every flag with its trap; read it before planning a
capture, a walk script or a rig run.

## Writing a test

How a test is written — what it builds, what it mocks, what it holds — is **writing-tests**'s.

## What a suite owes the runner

- **A suite leaves nothing changed**: after every suite the runner compares the shared state with
  what it was before and fails the suite that changed it (`tests/shared_state.gd`; a `LEAK` line
  names the field). A suite gives back what it took; an exemption is a field with a reason, never
  a convenience.
- **A new suite takes the runner typed**, `func run(t: TestRunner) -> void:`, `TestRunner` being
  the `class_name` of `tests/run_tests.gd`; a bare `run(t)` is a `LOAD FAIL`
  (**writing-tests**, "A suite is typed, and opens with the typed runner header").
- **A failed check's `FAIL` line names its suite** (`FAIL  test_run_flow.gd: message`), so a sharded run's list of failures needs no rerun to be attributed.
- **A suite never quits the tree**, which ends the process and drops every later suite of the
  shard; code that quits is driven through a stand-in (`tests/route_rig_no_quit.gd`).
- **An engine error is a failed run, whatever the checks say**: `tools/test.sh` exits non-zero on
  `ERROR:`, `SCRIPT ERROR` or `Parse Error` in Godot's output, so bad input fed on purpose goes
  through a path that reports by return value (`JSON.new().parse()`, not `JSON.parse_string()`).
- **A leak at exit is a failed run too**: the engine prints `WARNING: N RID of type "CanvasItem" was
  leaked.` or `ObjectDB instances leaked at exit` as the process ends, after the closing line and over
  exit 0, and `tools/test.sh` exits non-zero on such a line and prints it. The engine does not say
  which suite left it, so the report lists the suites the process ran and one is found by running
  them alone. There is no allow-list: the suite that leaks frees what it took.
- **A log past 50 MB stops the run**: `tools/test.sh` kills the process, removes the log and
  names the first error lines, and a script under `src/` that does not compile ends the run before
  any suite.
- **A run is read through `tools/test.sh`'s verdict and from a file, never through `tail`**: an
  error in a suite's own `run()` counts no failure, and `tail` prints nothing until the end.
- **Every tool's import pass (shell or Python) runs through `godot_import`** (`tools/lib_godot_import.sh`), so the editor it
  starts does not re-save a file the player has open in it with its indentation converted.

`references/runner.md` has the detail; read it when a run fails in a way these lines do not
explain, and before changing the runner or its fixtures.

## Proposed, not asked for

- **Which part of the local run a builder owes** ("What runs where"), everything only where every suite
  loads what changed because it takes longer than about 15 minutes, is the orchestrator's rule
  (snowy-elk). The player's words are that builders can verify locally.
- **That a change which moves where anything is at a given moment owes `tools/scene-recipes.sh`**
  ("What runs where"), and that this hand run is enough, with no CI job that plays the scenes, are the
  builder's proposal (tall-chipmunk).
- **That a check of how fast something ran asserts its bound only where `CI=true` and prints its
  time otherwise, that a new one does the same, and that each script does it through one helper**
  ("What each one cannot see") are the filer's proposal, open to the player's correction
  (inbox #1307 in grassy-trout); the plainer alternative is the rule alone, with local failures still reported.
