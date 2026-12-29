---
name: verify
description: How to verify a change in this project — the verification commands, experiment evidence retention, what each check cannot see, the built page in a browser, and the dev flags that make a picture worth taking. Load this BEFORE committing anything, running or changing a test, or collecting experiment evidence.
---

# Verification

- **Before committing: `tools/game.sh check` for `game/`, `./tools/lint.sh` for a governed doc, `./tools/pycheck.sh` for `tools/*.py`.**
- **Before a pull request is handed over: `tools/ci-local.sh`, as far as "What runs where" says.** GitHub's
  run comes last, on the merge result, when the pull request is landed; no push starts one.
- **No check opens a window or reaches a player's save**: the page is played in a headless Chrome.
- **A green check says nothing about a run, the page or the picture**: play a minute and read the log back, open the picture.
- **A time a test reports is read from CI's run of the pull request, not a local one; a test-time optimization is compared locally while written and proven by CI's timings.**
- **Evidence about anything that moves is a burst, not a still.**
- **No warning is left standing.**
- **A check that compares a doc with the code is a `tools/` script in CI's `gates` job**, never a test.
- **Evidence a doc points at is committed under `docs/evidence/`, and kept small: the format and size of a new picture or clip, and the cap of every file, are session-captures'.**

## No warning is left standing

**A warning is fixed at its cause rather than read around** (woolly-finch 19): one of the compiler's or of
`clippy`'s, which `tools/game.sh check` fails on, and one the page prints in the browser's console or in its
log, which is read.

## No window on the player's screen

`tools/game.sh shot`, `burst` and the page's own scripts play the page in a headless Chrome, in a browser profile of
their own that is thrown away, so they open no window and reach nobody's save, and several may run at once,
from different worktrees. `tools/game.sh serve --open` opens the player's browser, so an agent leaves
`--open` out: a window that opens takes their screen, and one that loses focus may never close
(woolly-finch 1).

## The commands

```sh
tools/game.sh check                # format, what each crate may name, clippy, all tests
tools/game.sh check crowd          # the same for one crate
tools/game.sh test crowd           # its tests alone
./tools/lint.sh                    # the governed docs, if you moved one
./tools/pycheck.sh                 # ruff, mypy and the unit tests for tools/*.py, if you touched one
tools/cost-table.sh --check        # docs/COSTS.md against the rows, if a row or a constant moved
tools/game.sh shot out.webp 3      # one still, 3 seconds after she can walk (--png: a PNG)
tools/game.sh burst folder 3       # a folder of pictures of those 3 seconds, for tools/clip.sh
tools/game.sh serve                # the page built and served, to play
```

`check <part>` is a part's own, takes seconds and is green before the part is handed in; a change to a
contract is checked over the whole workspace, with no name. `tools/game.sh --help` lists the rest.

## What runs where

**A builder verifies on their own machine; GitHub's run of a branch is asked for once the pull request
is ready to be merged, to see whether something was missed; `main` runs everything at every commit**
(snowy-elk). `tools/ci-local.sh` runs what CI runs, by CI's own job names (`--only`: `gates`, `hooks`, `rust`, `page`,
`cost-table`), and ends with what it did not run. **Name that run and what it left out in the pull request's description**: it is what a
reviewer reads in place of CI.

**Which of it a builder runs before handing over** goes by what the change reaches:

- **A change to the game:** `tools/game.sh check`, which CI's job `rust` runs too, with `tools/test_game.sh`,
  which plants one break of each kind and has the check name it; `tools/ci-local.sh --only gates,hooks,cost-table,rust`
  where the pull request carries more than `game/`. A red one at GitHub is reproduced here with the same
  command, never by pushing to ask a question.
- **A change to what the page does in a browser** (the shell, the root's page, `index.html`, what the page
  fetches): `tools/ci-local.sh --only page` too, which needs a Chrome (`--browser PATH`).
- **Only the parts that read it, where nothing the game is made of changed** (a tool, a skill, a doc):
  `--only gates,hooks`, and `cost-table` where the script changed is one it runs.

## What the check holds and cannot see

- **It plays every staged scene of `scene-recipes/` to its end** (the crate `scene-recipes`), so a change that
  moves where anything is at a given moment can fail there; `tools/game.sh scenes <name>` plays one.
- **It runs natively and unoptimized**: an overflow stops a test and passes silently on the page, and a
  fetch, a key, the store and WebGL are only on the page. `check` runs no browser.
- **A comparison with a recording of the old game is made on the builders' Linux, not at GitHub**: the old
  game's sines are those of the system's own library, whose last bits differ from version to version. The
  report names each comparison and its outcome. Equal to the bit says nothing about how it feels, nor about
  the speed on a phone, which is measured in a release build on the phone.
- **Name in the report what was not checked**: a moment no recording has, a branch no test reaches.
- **Two pictures are compared only when the browser drew both by software**, since a graphics card's
  pixels differ from the next one's.

## The page

**CI's job `page` builds the page as the candidate, by the action the deploy builds `main` with, and plays it in the
runner's Chrome** (`.github/actions/web-browser-check`). It runs on every push to `main` and on a pull request whose
tests were asked for that changes `game/`, `art/`, `assets/` or what the job is made of (`tools/ci_classify.py`,
`skips_new_page`; a Markdown file counts for nothing). `tools/ci-local.sh --only page` runs the same here, and each
failure is a sentence that says what a player would see, with pictures kept only then.

**It holds** (`game/crates/the-game/page/try.mjs`): the page starts; what is downloaded before she can walk stays under
the bound, `MOST_BYTES_UNTIL_SHE_WALKS` in that script, which the pull request that makes the page larger raises and
says why; no file the page asks for is missing; nothing says that it is loading; the title stands; a day is begun by a
key and, on a touchscreen, by a tap, and Escape and a tap cut its opening shot; the street scrolls under her as the arrow
keys are held and after a tap on it; Escape and the pause button stop the world and both ways of going on start it again;
under `?debug=1` the day's map comes by the address and by `M`, and on the released page not at all; the browser reports
no error and the page's log holds no fault.
`game/crates/the-game/page/kept.mjs` then closes the page and opens it again: the run is there and a day left in the
middle costs its nerve, a private window and a browser that keeps nothing cost no play, a run the old game saved goes on
where the page is built as `release` or `rc` and does not come back once it is thrown away, a page built with no channel
never looks for one, the old game's save stays as it is and nothing is sent. Both hold of a page built for any channel
(`NAPPY_CHANNEL`). Then the shell's own check (`game/crates/shell/page/check.mjs`) plays the try-out page.

**It does not hold:** anything of a day past its first seconds (no loss, no evening, no second day), sound, how it
looks (it tells that the picture moved, stood or dimmed, never what is in it), speed or memory on a phone, another
browser than Chrome, a graphics card (the processor draws), or a sheet that nothing asks for in those seconds. Its
bound is on bytes and says nothing of how long a phone takes with them.

**A failure of `page` fails `test`, on a pull request and on a push to `main` alike**, so nothing is published from a
`main` whose page does not pass. A push that only moves the root is published over a failed `test` (**committing**,
`references/releasing.md`).

## What `test` means on each kind of pull request

**What a green `test` says depends on the files the pull request changes**, sorted by
`tools/ci_classify.py` in CI's first job, never by the title. There is none until the tests were asked
for on the head as it stands.

- **On a pull request that changes code**: every check ran and passed: the repository's consistency checks,
  the check of the game, and the page where it changes what the page is made from.
- **On a docs-only pull request** (every file Markdown or under `docs/`): every consistency check ran and
  passed, and every test of the game was skipped (bouncy-heron 20): the jobs `rust` and `page`. The two kinds
  are told apart by what a check is about, not by how long it takes. A skip of `rust` on any other pull
  request, or on `main`, fails `test`.
- **On a queue update** (every file under `docs/todo/`, `docs/review/` or `docs/playtests/`): as
  docs-only, plus the queue update's mechanical checks.

The consistency checks are the job `gates` (the doc lint, the CLI help test, the agent-role test, the Python
gate, the telemetry table's check `tools/ci_telemetry_kinds.py`, that of the README of the recorded walks
`tools/ci_steps_readme.py`), the job `hooks` and the job `cost-table` (`docs/COSTS.md` against the rows),
and on a pull request those that read its files and its description:

- no file it adds is a handoff file (`tools/ci_no_handoff.py`);
- every inbox note it names on a `Filed from #N` line is the player's and is copied word for word
  into a playtest file it adds (`tools/ci_transcription.py`);
- on a pull request touching code, it resolves a queue item and files a record, or says `No queue
  item: <reason>` (`tools/ci_code_pr_queue.py`);
- on a queue update, it rewrites no playtest and deletes nothing open unaccounted for
  (`tools/ci_queue_update.py`);
- on a pull request touching `tools/` or `game/`, its description answers the
  architecture questions or says `No new piece or dependency: <what>` (`tools/ci_pr_questions.py`);
- a deleted item with a section `## What the player said of it` leaves every sentence quoted there in a
  record the pull request adds or changes, with something said beside it, or in such a section of an
  item it adds or changes (`tools/ci_model_items.py`).

**A new check that compares a doc with the code is a `tools/` script in CI's `gates` job**, not a test of a
crate: the job `rust` is skipped where documents alone change, a README under `game/` included, and it checks
out no `docs/`.

## What each one cannot see

**A time a test reports is read from CI's run of the pull request, never from a local one, bar
the optimization case below** (inbox #1307 in grassy-trout): a test's duration, a check that
holds how fast something ran. CI is where a time matters, and a local run's time is information,
which a report or a review does not list as a failure. **The rule is about tests, which are what
CI measures** (inbox #1307 in grassy-trout): while an optimization of a test's time (the speed
of the test run itself) is being written, its versions are compared locally and in quick
succession, since CI's cycle is too slow for that, and the proof that it works is CI's timings,
which are more reliable than a local machine's; `tools/request-ci.sh` gets such a run before the pull
request lands, and a builder reads the times from that run's logs (`gh run view <run id> --log`). A
measurement of the game is outside the rule and is measured as its brief says, with the machine's load read
beside it (`references/captures.md`, "A measurement is read with the machine's load").

**Proposed:** a check of how fast something ran asserts its bound only where `CI=true` (GitHub
Actions sets it) and prints the time as an information line otherwise (see "Proposed, not asked
for"). The timed cases of `tools/test_rules_hooks.sh`, `tools/test_codex_hooks.py` and
`tools/test_agent_identity.py` do. A timeout that stops a hang still fails a local run, and so does
`tools/test_cli_help.sh`'s wait_or_kill bound, which checks that a wait ends, not how fast a
thing ran.

**A green `check` says nothing about whether a *run* behaves.** A run writes an ordered log; if you changed
anything the player experiences, **play a minute of it and read the log back**
(`game/crates/the-game/page/look.mjs --walk ... --log`, or play it in `serve`). A meter
that climbs while its breakdown says nothing feeds it, or a line that calls a far thing "in reach", shows
nowhere else.

**A green `check` says nothing about whether the game looks right**: it draws no picture of the page. A thing
drawn over the wrong ground, or a pattern that reads as static, is found only by opening a picture.

**Where a run cannot be played, walk a rig and read the meter.** A throwaway test in the part, which writes
its numbers to a file and is deleted before committing, is the headless stand-in for the minute of play, and
those numbers are how a balance constant gets **set** rather than derived. It is what catches a pedestrian
ploughed along the sidewalk in permanent contact, or a contact radius that leaves **no line to walk** on a
two-tile sidewalk.

**A probe worth running again stays in the tree, not deleted and not run with the tests**: a test marked
`#[ignore]` behind a command of `tools/game.sh`, as `placements` is, so that measuring it again afterwards
means running the same thing rather than reinventing it. Never park one on a branch: a branch is invisible
from the tree, and `git branch` should only ever answer *is there work that is not on `main`*.

**A rig that steps the parts is not running the whole, and the gap is silent both ways.** When a rig
drives a part by hand, ask what the root was doing around it, and if the answer is "keeping
something bounded", the rig is not slow, it is wrong.

## What evidence is checked in

**Every log, telemetry map or screenshot a doc points at gets copied into `docs/evidence/` in the
same commit as the sentence that points at it, and experimental evidence is compact by default.**
`references/evidence.md` says which artifacts of a playtest or a rig run are kept, what the
folder's README records and what an experiment checks in beside its conclusion; read it before
committing anything under `docs/evidence/`. In an agent's sparse worktree a new evidence file is
committed with `git add --sparse <path>`.

## Dev flags

**A picture of a standing player is a picture of almost nothing**, since the crowd and the
events are built around her while she is going somewhere: a capture walks (`--walk`), and from the
doorstep north only climbs her front step to the door. **Evidence about anything that moves is a burst, not a
still** (`tools/game.sh burst`; PLAYTEST-56; woolly-finch 16). **Any capture whose timing is hard to hit adds
`--invincible`** (woolly-finch 17), unless it is meant to show a cost or a loss. `references/dev-flags.md`
has the flags with their traps, and `references/captures.md` how a picture is taken and why one fails; read
them before planning a capture or a walk.

## Writing a test

How a test is written (what it builds, what it mocks, what it holds) is **writing-tests**'s; where it stands
and what a recording is are **rust**'s.

## Proposed, not asked for

- **Which part of the local run a builder owes** ("What runs where") is the orchestrator's rule
  (snowy-elk). The player's words are that builders can verify locally.
- **That a check of how fast something ran asserts its bound only where `CI=true` and prints its
  time otherwise, that a new one does the same, and that each script does it through one helper**
  ("What each one cannot see") are the filer's proposal, open to the player's correction
  (inbox #1307 in grassy-trout); the plainer alternative is the rule alone, with local failures still reported.
