---
name: writing-tests
description: How a test is written — a suite tests the one module it is named for and mocks every other real object, a test reaches the game the way the game does (methods and seams the game uses, game state through the game's writers, drawn art through an injected drawer), a realistic mock is made in two steps, which suites combine modules and why, and what a test holds and what holds nothing. Load this BEFORE writing or changing a test.
---

# Writing tests

- **`test_<x>` tests only `<x>` and builds no real object it does not test: it mocks it.** An exception gives its reason in the suite's header.
- **Only collaborators that do something are mocked**; plain values and data are built as they are.
- **A realistic mock is made in two steps**: build the real state and read off what the test uses, then commit only the mock.
- **A test never asserts what a setting is**; a relationship between settings that encodes a guarantee stays.
- **A recording of the code's own output, a setting kept for a reason, a copy of the code, an outside party's literal and a number the player approved** each get their own answer ("Five kinds that look like restatement").
- **A test holds nothing when** the game cannot reach its setup, it asserts back what it just set, it would pass with the code deleted, or another suite already holds the behavior.
- **A public member only tests read is deleted, or made internal when its own file uses it.** `tools/check_test_only_members.py` fails a new one; fix the member, never list it.
- **A suite, a rig, a fake and a probe are typed like the code they test**: a new suite opens with the typed runner header and carries no opt-out line.
- **A test reads what it tests only through methods**, never another object's field.
- **A test reaches the game the way the game does**: through methods and seams the game itself uses; a private read is a sign to look again.
- **A mocked city for one specific interaction; a generated map for a realistic walk; a measurement across generated cities is no test; a failing seed is investigated, never swapped.**
- **The suite exits clean**: a leak warning at shutdown is a real retain bug, and `tools/test.sh` fails the run on it.

Test what a screenshot cannot see, and screenshot what a test cannot judge. How a change is
verified (the commands, CI's kinds of pull request, the dev flags, the rig traps) is **verify**'s;
how a test is written is this file's.

## A suite tests the one module it is named for

**A test builds no real object it does not test, it mocks it, and a test module `test_<x>` tests
only `<x>`: a hard rule, with an exception only for a stated good reason**
(inbox #1159 in gray-dolphin).
Break the problem into components that can be tested apart, and test each in its own suite. Confirm a
component's correctness by injecting its dependencies through the paths the game itself uses, a
fake or a mock that records what it is asked handed in where the game hands the real one. A test
that reads a private member or opens an escape hatch is a sign to look again: it is a sign of
testing too much at once, of not injecting as intended, or of testing internals where the outside
behaviour is what matters, and those are examples, not the only reasons
(inbox #1018 in brisk-ferret). Where a component has nothing to hand a fake to,
**designing-classes** says what its design owes.

- **Only mock what you do not want to test** (inbox #1159 in gray-dolphin). A check whose subject
  is another object's answers is not this suite's; it
  moves to that object's own suite, rather than keeping that object real here.
- **The real logic is checked once, in the real object's own suite** (inbox #1156 in gray-dolphin). Do not retest
  a component another suite already tests: the general drawing code is tested once, not again by
  everything that draws through it (inbox #1018 in brisk-ferret). The city is built only by a
  direct test of the city, or by a suite that gives its reason (inbox #1156 in gray-dolphin;
  inbox #1159 in gray-dolphin).
- **Mocking makes the suites faster** (inbox #1159 in gray-dolphin): a fake holding a handful of answers is built
  in no time, where generating a city and planning a day is slow setup.
- **Plain values and data are built as they are** (a position, a day's spec, a `Tuning`
  constant); only collaborators that do something are mocked (inbox #1159 in gray-dolphin).
- **Which map a test uses depends on what it checks** (inbox #1172 in gray-dolphin; inbox #2130 in
  calm-magpie). A test of one specific interaction between her and her surroundings, an edge case,
  uses a mocked city: the hand-drawn map built to the case, made as the realistic mock in two steps
  ("A realistic mock is made in two steps"), so no seed is searched for and a change to the generator
  cannot move the case; a seed pinned for what the generator happens to lay there is a recording of the generator ("Five kinds that look like restatement"). A test of a realistic walk uses a real generated map: it
  needs what only the generator guarantees (the whole street network the crowd's lanes run on, a
  home, calm ground; on a hand map smaller than the full 11×11 blocks the crowd walks off the edge).
  A suite that builds a `City` on either kind and is not a direct test of the city gives its reason
  in its header, as the rule below requires.
- **A measurement across generated cities is not a test** (inbox #2130 in calm-magpie). A density, a
  share or a spread read over many cities has no expected result to fail on, only a floor that one
  seed's noise can cross, so it leaves the suite and becomes a measurement tool, which still reads
  generated cities, since a measurement must come from a city the generator can produce (inbox #1172
  in gray-dolphin). The rule the measurement stood in for is tested on a mocked city, where the
  expected result is exact. A sweep that asserts an exact guarantee of every generated city (the
  street network is connected, every day-1 city has a tutorial route) is a test of the generator, in
  the generator's own suite.
- **A failing seed is investigated and never swapped for one that passes** (inbox #2130 in
  calm-magpie). A test that fails on its seed after a change fails because of the game, the rig or
  the test, and finding which is the work, since a swapped seed can hide a defect the game has or a
  check that passed by luck. A case that needs a seed to come out right is a case to mock.
- **A suite a pull request touches for another reason is converted only as far as the pull
  request's change reaches** (inbox #1159 in gray-dolphin).
- **A test reads what it tests only through methods** (inbox #1182 in gray-dolphin): a field becomes
  the method the game asks, or a realistic mock made in two steps, and a member only a test then
  reads goes internal or is kept with its reason (below). `tools/check_field_reads.py` does not
  read `tests/`; its header says how a suite's reads are found (a run over a scratch copy of the
  tree with `tests/` moved under `src/`).

**Responsibilities are combined only for a stated good reason** (inbox #1159 in gray-dolphin), such as a guarantee
that spans modules or the game's composition. The reason
is stated in the suite's `##` header comment, in words a reader can check, so a combined suite
without one reads as a suite to split. **Any suite that builds a real city and is not a direct test
of the city gives its reason** (inbox #1159 in gray-dolphin), in its header. The ones that do,
each for the reason its header states:

- **`tests/test_event_manager.gd` stands the event manager on drawn streets, on a generated map for
  the cases that start a day through it, and in a real `City` for the one case that asks the city's
  own dawn**; its header says which and why.
- **`tests/test_van_takes_a_passer_by.gd`** stands a real van, its man and a real crowd on a generated map's
  street, wired through the one seam the composition root hands them (`PassersBy`): the guarantee spans the
  events and the crowd, that the walker the crowd gives up is the one the man holds, in its coat, on the frame
  it leaves the crowd, and that the crowd's count is the day's afterwards.
- **`tests/test_full_run_a.gd`, `_b.gd` and `_c.gd`** (one seed each, the run in
  `tests/full_run_rig.gd`) play three seeds through all 14 days with time actually advancing: the
  game's composition is what they test. Keep it that way: a version that only *plans* each day
  leaves the mobile one-shots unfinished and the whole successor-and-scar chain untested while the
  test passes.

## A test reaches the game the way the game does

**A test reaches the game through what the game itself offers, methods and seams its own code
uses** (inbox #813 in curly-moose; minty-lemur #794). A private read is a sign to look again, not
a hard rule (inbox #1018 in brisk-ferret; "A suite tests the one module it is named for", above),
and reading only through methods is the paragraph above. One command lists the places to look,
each file with its line count: `rg -c '^[^#]*(\.\_[a-z][a-zA-Z0-9_]*|\.(call|callv|set|get|call_deferred)\("_)' tests -g '*.gd' -g '!tests/probes/**'` counts the lines that read a private member, one named in
a string included.

It skips comment lines and reads every file under `tests/` but the measurement probes (the rigs, the
fixtures and the helpers the suites share as well as the suites). A file it prints is a file with a
private read. Its `##` header states why where there is a reason (a suite that holds a private bound
apart from the choice it serves, a runner that reads a table of statics by name because comparing them
is its job, a suite that changes one input at a time where no game path does, to prove a cache
notices, a helper that merges two instances of its own class and reads the other's fields). A printed
file whose header states none is looked at again, and its read fixed or its exception written. The list of files is
read from the command, not from this file. **What it does not see** is a private name held in
a variable, an override of a private method, a game collection edited by hand, and a public member
only tests call (`tools/check_test_only_members.py`, below, holds that last one).

- **A seam is one the game itself uses** (minty-lemur #794; inbox #1095 in curly-rabbit). A member
  made public, or added, has a caller among the game's own classes or is a dependency the game's
  own code hands in (a hand-in, below). A public member only a test reads is not a seam, however
  it is named. Where the game has no reader, the test goes through what the game exposes: what is
  drawn, a signal, real input and frames.
- **A suite drives a step of the tick by hand only where the step is the tick's own**: the tick
  calls exactly that step, so the two cannot drift. The real ticks must have been measured as
  slower, or as running what no case asks about, and the measurement goes on the member's `[kept]`
  line in `tools/test_only_members.txt`.
- **A test writes game state through the game's own writer** (`RunState.add_scar()`,
  `close_streets()`, an `EventPlan` handed to `EventStreaming.add()`, and the like). State no
  game writer reaches alone is written through the game's accessors or the save's round trip
  (`to_data()`, `restore()`). This extends "A test whose setup the game cannot reach holds
  nothing" (below; inbox #1097 in curly-rabbit).
- **A holder of drawn art (a building's roof, an event's picture) is tested with an injected mock
  drawer that confirms every element is drawn** (inbox #1018 in brisk-ferret). Where the elements
  stand is tested apart, through the random draws as a function of the seed, and the general
  drawing code is not retested ("The real logic is checked once", above).

## A suite is typed, and opens with the typed runner header

**Test code is typed wherever the language can type it, as the code it tests is** (inbox #1280 in olive-ferret);
**godot**'s "Types" owns the rule and says what the engine fails and what it cannot type. **A fake
goes in through a public seam, so nothing stays untyped to make a test work** (inbox #1280 in olive-ferret): the
seam's parameter has a type, and the fake extends it, as `tests/recording_log.gd` extends
`Telemetry` and is handed to `main.use_run_log()`.

**A new suite opens with this one line**, and every function it hands the runner to takes it the
same way, `t: TestRunner`:

```gdscript
func run(t: TestRunner) -> void:
```

The runner, `tests/run_tests.gd`, is `class_name TestRunner`, so that the header is one line and
a suite preloads nothing to name it (inbox #1282 in grassy-trout). `t.check()`, `t.close_to()` and
the runner's own `Node` calls (`t.add_child()`, `t.get_tree()`) are then typed calls. A bare
`func run(t)` does not parse: the parameter is an untyped
declaration and `t.check()` an unsafe method access, and the suite is a `LOAD FAIL`. **No suite
opts out of the typing warnings**: `tools/check_field_reads.py` fails a file that carries an
`@warning_ignore` of them.

## A realistic mock is made in two steps

**First build the whole real state and read off the external information the test uses; then
replace the state with a mock holding only that** (inbox #1159 in gray-dolphin). The values a fake answers come from
what the real objects answered in the same situation, so the test keeps checking that situation and
its setup stays one the game can reach (below). **The committed test holds only the mock**: neither
the real build nor the step that read it off survives into the pull request.

## What a test holds

- **Always tested:** meter arithmetic, falloff and the fairness contract, generator guarantees
  across many seeds, scheduler determinism, day outcomes, ending selection. These are the places
  where a bug is invisible until it ruins somebody's run.
- **Not tested, checked by eye:** layout, colour, readability, whether a cue is legible from across
  a street.
- **A test never asserts what a setting is** (inbox #1159 in gray-dolphin). A test that
  reads a setting only to restate it goes, since it only doubles the work of a change
  (PLAYTEST-67): asserting `act_for_day(4) == 2` when `ACT_START_DAYS` is
  `[1, 4, 8, 12]` is the table restated, so moving an act boundary means editing the constant *and*
  editing the test, and no arrangement of those two numbers was ever going to disagree. Neither a
  setting with a written reason nor a number the player approved is an exception: the first is
  tested through its reason, the second through the behavior they approved ("Five kinds that look
  like restatement").

  **The kept relationship tests stay, since they encode a guarantee between settings**
  (inbox #1173 in gray-dolphin). A fairness floor, the difficulty ramp (a late day
  holds more events than an early one) and a derived number kept in step with its setting (the
  flash curve's shape `FINALE_DISTANT_FLASH_SHAPE_B` is solved from the mean wait
  `FINALE_DISTANT_FLASH_MEAN_SECONDS` between the building's distant window flashes, and the test
  catches the two going out of step) all stay; a test that only restates one setting's
  value goes. `car_horn_time(road) >= required_horn_time(road)` fails when somebody shortens the
  horn below what is fair, because it encodes *why* the number has a floor rather than what the number
  is: it says **"you broke the thing the number was for"**, never **"you changed a number"**.

  Three that look prunable and are not: a **guard that a sweep was not vacuous** (`"there were cells
  to ask (%d)"`) is what stops a passing test from having checked nothing; an **ordering between two
  constants that encodes such a guarantee** survives every rebalance that respects it; and any defect **verify**'s "What each one
  cannot see" names, which has already shipped once.
- **A test that is true by luck is worse than no test**: if it would pass with the code deleted,
  or passes only on the seed it was written against, it is not holding anything; a seed that
  fails is investigated, never swapped ("Which map a test uses", above).
- **A check that asserts back what the test just set holds nothing**: it sets a field, then reads
  the field; it hands a fake a value, then reads the value off the fake. It can only be true, so
  it cannot fail (inbox #1097 in curly-rabbit).
- **A test whose setup the game cannot reach holds nothing the player can meet** (inbox #1097 in curly-rabbit). The
  shape is a state only the test can create, such as a field set through a method that only that
  test calls: the check passes on a situation that never happens in play, and the method is dead
  weight kept alive by the test. The exception is input the game does not control, such as a corrupted
  save on disk or a browser's answer, which can really happen and is worth testing. The fix is to
  reach the state the way the game does, or to delete the test and the member with it.
- **A public function only tests read is deleted, and its test hands in a fake or reads what the
  game shows** (inbox #1095 in curly-rabbit). It stays only when both hold: the information cannot
  be had another way, and the test needs it to confirm the behavior; such a case may hint that its
  module's design is suboptimal. Its line goes in a kept group of `tools/test_only_members.txt` with
  the reason (the fairness helpers `Tuning.required_horn_time` and
  `sleepiness_gain_calm` are there, since the relationship tests above rest on them). The rule also
  reaches a var, a signal or a constant with no use anywhere under `src/`,
  a constant nothing reads being the same dead weight.
- **A public function only its own file and the tests use is internal** (inbox #1098 in curly-rabbit): it gets the
  underscore, and its tests check what the class does from outside. A function stays public only where
  nothing outside can confirm the behavior, with the reason written down on its line in a kept
  group of the list. The rule also reaches vars and signals, and not constants, since a test
  reading a constant to assert a relationship is what this policy wants; a constant is flagged only
  when nothing under `src/` uses it, its own file included.
- **A hand-in**, a `use_*` setter that hands the object what it depends on (a clock with a
  wall-clock default included, as the mode button, the return window, the title screen and the
  touch controls take), stays public and sits in a kept group with that reason, since the game
  uses its default and a test hands in a fake (dependency injection, minty-lemur #794; mocking,
  inbox #1095 in curly-rabbit).
- **`tools/check_test_only_members.py` (CI's `gates` job) holds the two rules above**: it fails a
  test that reads a public member nothing else under `src/` reads, unless
  `tools/test_only_members.txt` lists it. Its `--help` and the header of that list say what it
  counts as a reader and what each group is. What a builder does about it:
  - **A failure is answered by fixing the member, never by listing it.** The list's `[no reader]`
    and `[own file only]` groups only shrink, and CI fails a line added to either.
  - **The pull request that fixes a member deletes its line**, which the check prints as a `REMOVE`
    line once the line is stale.
  - **A `[kept]` line carries its reason after the `#`**, and whether the reason holds (the
    player's exception, a hand-in, a line the check misreads) is the reviewer's to read. A member a
    game reader reaches only through a string (`call("name")`, `has_method`) is a false failure
    and goes there with that reason.
  - **A file move carries its lines, and a renamed member does not**: a moved file is tracked
    first (`git mv`, or `git add` it), so git reports the rename and the check pairs each line; a
    listed member that is renamed is fixed, or kept with its reason.
  - **A merge of `main` that conflicts in the list is resolved by
    `tools/merge-test-only-members.py`**, which replays the branch's own added and removed lines on
    main's file.
  - **What the check cannot see stays review's**: a member whose name is also a word in another
    file, and a test of an unreachable setup.
- **A duplicate test is deleted** (inbox #1097 in curly-rabbit): the same behavior already tested by another suite
  is a second place to edit and no second chance to catch a bug. Search `tests/` for the behavior
  before writing a test, and if a suite holds it, extend that one.
- **An identity is not the property.** Asserting a relationship that is *true* but is not the
  condition the sentence beside it claims pins nothing.
- The suite must exit clean. **Leak warnings at shutdown mean a real retain bug**, and `tools/test.sh`
  fails the run on one (the report names the process's suites, not the one that leaked: run them
  alone to find it).

## Five kinds that look like restatement

**A search for restatement finds five kinds that are neither a setting's bare value nor a relationship
between settings, and each is told apart by what it holds** (inbox #2103 in curly-dolphin, the test
audit's third question; the answer for each is the filer's, "Proposed, not asked for"). Each says what
the kind is, what it holds, what to write instead and one example in the tree.

- **Output recorded from the code and re-recorded holds only that nothing changed.** A golden file, a
  generated city pinned by a seed for what the generator happens to lay there:
  each is made by running the code and keeping what came out, so it passes on the code that made it,
  fails on every change to that code or to anything the code reads, and is cured by recording again,
  which no reader can tell from a defect hidden; a restatement doubles the work of a change
  (PLAYTEST-67). It says nothing about what the output is for. (The route rig's recorded walk stays, the one
  recording kept by the player's choice: it is the only suite that notices a change in where events are placed, so it
  is re-recorded when placement changes on purpose until another suite notices that, and a walk run only now and
  then is no substitute, since it would be forgotten and never run; inbox #2491 in mossy-lark.) **Write the property the recording
  stood in for**: for a log, the lines the module under test writes for each event it handles and
  their order, leaving every other module's lines to its own suite; for a seed, the hand-drawn map
  built to the case, since a case that needs a seed to come out right is a case to mock ("Which map
  a test uses"; inbox #2130 in calm-magpie). **A recording the code does not make stays**: an old
  save kept on disk is input the game does not control, is never regenerated, and the loader must
  keep reading it. The test: if one command regenerates the file from the code and the test passes
  again, it is a recording. *Example:* the scripted run's whole log in
  `tests/fixtures/observed_run_log.txt`, read by `tests/test_observers.gd`, is mostly the day
  planner's own lines, so every feature that changes the planner re-records it, while the observers'
  own notes (a day begun, a loss, a nerve, an ending) are a small part of it.
- **A single setting kept for a written reason is no guarantee until the reason is tested.** The
  comment beside it says why the value matters, and the reason is true, but the check reads the
  setting back and compares it with the value: a deliberate change edits both, and a breach of the
  reason that leaves the value alone passes. It is no exception to "A test never asserts what a
  setting is" (PLAYTEST-67). **Write the check of what the reason names**, through the game: the
  world the camera shows is the same at several window sizes; or, where the reason is two settings
  kept in step, the relationship, naming both sides. *Example:* `display/window/stretch/aspect == "keep"`,
  whose reason is that every screen shows the same slice of the city, so a screen-edge badge comes down
  at the same moment for everyone: `tests/test_danger.gd` resizes the root window to a wide, a square-ish,
  an ultra-wide and a portrait size and checks that the visible slice stays the one the viewport is built for, which
  fails with the aspect set to `"expand"`, where a headless run sees the difference.
- **A copy of the code written out again, to check an optimization of it, restates the code unless it
  is independent.** A copy that follows the code whenever the code's behavior changes is two places to
  edit and checks nothing. It holds something only when all three hold: it is the unoptimized meaning,
  written apart from the code and kept among the fixtures with a header that says so; the test
  compares it with the optimized module over many inputs, exactly or within a stated tolerance where
  the optimization reorders arithmetic; and the module has no path without the optimization to compare
  against. **Where the module has such a path** (a switch, an uncached call), the test compares the
  two paths and the copy is deleted, since the real logic is checked once, in the real object's own
  suite (inbox #1156 in gray-dolphin). *Example:* `tests/fixtures/prediction_reference.gd`, the
  projection arithmetic before the cache, which `tests/test_prediction_reuse.gd` compares with the
  cached projection since the module has no cache-free path.
- **A literal that an outside party reads holds the contract, not a setting.** A name a service
  receives, a file format on disk, a protocol: something outside the repository holds the literal, so
  changing it breaks that outside in a way no suite sees (a renamed GoatCounter event starts a new
  series on the page, `docs/TELEMETRY.md`; "telemetry" primarily means GoatCounter, azure-tapir #527).
  A search reads it as restatement and it is kept. **The literal is written in the test as text and
  never read from the constant that sends it**, since a check that reads the constant lowers its bar
  in step with it. *Example:* the GoatCounter names in `tests/test_visit_counter.gd` and
  `tests/test_observers.gd`.
- **A number the player approved after measuring it is guarded as the behavior they approved, never as
  the setting.** The player judged the number by playing it, so the builder cannot re-pick it, and a
  failing check says that the approved feel moved and the change goes back to the player. It is no
  exception to "A test never asserts what a setting is" (PLAYTEST-67): the check measures what the
  game does as the player met it (the seconds a walk takes, per answer, through the game's own walk),
  written as literals, with the player's statement cited in the test's doc comment (PLAYTEST-145 12).
  A number the builder chose, or one the player merely did not object to, is a setting, and one still
  being tuned is not approved yet. A test that only restates the approved number is removed like any
  restated table (PLAYTEST-67), so the number is never guarded as a setting. *Example:* the day-3 dog's chase in `tests/test_events_pursuit.gd`,
  0.35s walking into it, 0.60s standing and 2.05s walking away, the lesson's own timing.

## In Rust

**All of the above holds for the game in Rust, `game/`**: one module a suite, everything else a fake,
a mock in two steps, no setting restated, nothing the game cannot reach. The checks named above read
GDScript and see none of it. What differs:

- **A module's tests stand in a file of their own**, declared `#[cfg(test)] mod tests;`: `foo/tests.rs`
  for `foo.rs`, and `tests.rs` beside `lib.rs`. A test that uses only what a crate makes public stands
  in the crate's `tests/`. There is no runner header, and a suite's reason for combining modules is its
  file's `//!` comment.
- **A part's tests name no other part.** What it asks of another is a fake of the trait in `ports`,
  and its map is hand-drawn, so they pass while every other part is empty (inbox #2897 in calm-ibis).
  A test that needs a second part belongs to the root, `the-game`.
- **A fake answers from what the test sets and records what it is asked.** One that works an answer
  out is a second implementation.
- **An old suite is carried over by the rule it holds, with its hand-made cases**, not line by line: a
  check that a node is in the tree, that a scene loads or that a type is right has nothing left to
  hold. Each check that is not carried over is named in the report with its reason, so that nothing
  goes unseen.
- **A recording of the old game is no recording of the code's own output**, since the new code does
  not make it: it is an outside yardstick while both games are there (**rust**, "Tests of a part, and
  recordings"). It still holds only the moments it has and says nothing of what they are for, so every
  rule has a test of its own beside it, and the recordings go when the old game does.
- **Test code is typed as the code it tests is, and a fake goes in through a public seam**, the trait in
  `ports` or what the part is handed, so that nothing is weakened to make a test work (inbox #1280 in
  olive-ferret).
- **A function is not made `pub` for a test**: `tests.rs` reaches private ones. A look at a private
  field is still the sign to look again that it is above.
- **Nothing is there for tests alone** (inbox #1095 in curly-rabbit), and `tools/game.sh check` holds it. A private
  or `pub(crate)` item that only tests use is dead code in the game's build, and fails on the compiler's warning. A
  `pub` item that nothing outside tests names fails `tools/lib_game_members.py`, which looks by name and says in its
  header what it misses; review searches for what it misses (`rg -w NAME game/crates`).
  - **A failure is answered by deleting the item**, its test handing in a fake or reading what the game shows. It
    stays only where the information cannot be had another way and the test needs it, on a line under `[kept]` in
    `tools/game_test_only_members.txt` with that reason.
  - **The list's other groups only shrink** (CI's `gates` job compares them with the pull request's base), and the
    pull request that deletes a listed item or gives it its caller deletes the line, which the check names as
    `REMOVE`.
- **Two floats are compared with `==` where the rule is "the same as the old game"**, and within a
  stated bound where the rule is about play.

## Proposed, not asked for

These rules above are the filer's or the orchestrator's proposals and readings, not the player's
words, and hold until the player corrects them. The citation is the player's word each one extends:

- **That a measurement across generated cities becomes a probe under `tests/probes/` or a script
  under `tools/`**, the builder's choice per measurement, whose figures go to `docs/evidence/`
  (**session-captures**) when the placement, the generator or the setting it reads changes; the
  player said only that it is a measurement (inbox #2130 in calm-magpie).
- **That a sweep asserting an exact guarantee for every generated city stays a test**, in the
  generator's own suite, since it checks a rule exactly; the plainer alternative, that every check
  over generated cities leaves the suite, is not chosen (inbox #2130 in calm-magpie).
- **That the full runs (`test_full_run_a`, `_b` and `_c`) and `test_observers` keep their
  generated city**, since they test the game's composition over a whole run, which a mocked city
  cannot play; what the rule changes for them is that a failing seed is investigated (inbox #2130 in
  calm-magpie).
- **A check whose subject is another object's answers moves to that object's suite** ("A suite
  tests the one module it is named for"), a reading of "only mock what you do not want to test"
  (inbox #1159 in gray-dolphin).
- **The rule that a test reads only through methods covers the suites, not the probes under
  `tests/probes/`**: a probe is a measurement script run by name that no suite runs, a reading of
  inbox #1182 in gray-dolphin, open to the player's correction.
- **A caller under `src/dev` counts as a game caller** ("A test reaches the game the way the game
  does"): a reading of the seam rule. The rigs and the scene-recipe runtime are the composition
  root in `tools/layer_map.py`'s layering, which makes them the game's own classes, and
  `tools/check_test_only_members.py` applies it (minty-lemur #794; inbox #1095 in curly-rabbit).
- **Driving the tick's own step by hand, with its measured reason**: the orchestrator's reading of
  the speed the player wanted from the suites (inbox #1159 in gray-dolphin).
- **The drawn-art answer covers any holder whose drawing nothing in the game reads back**, the
  roof art and the event pictures it was first applied to among them: the player asked for it as a
  general statement on designing unit tests, and the filer reads it that way (inbox #1018 in
  brisk-ferret).
- **A scene-level test lets real frames pass and calls no frame function by hand, and a line the frame
  count prints is a breach, not a sign to look again**: the refactor ticket's own rule (the
  records minty-quail, on the runner letting frames pass, and minty-quail-47), which the player's
  words do not hold. `rg -c '^[^#]*(\._(physics_)?process\(|\._(unhandled_)?input\(|process_frame\.emit)' tests -g '*.gd' -g '!tests/probes/**'` counts the lines that call a frame function or emit the frame
  signal by hand; it reads what the private-member command reads and prints nothing today.
- **A suite says why it needs state only the game's accessors or the save's round trip reach**, in
  its header (the writer rule above); the filer's addition, beside inbox #1097 in curly-rabbit.
- **The reason for a combined suite, or for a real city, is stated in the suite's `##` header
  comment** (inbox #1159 in gray-dolphin).
- **The test-only rule also reaches a var, a signal or a constant with no use anywhere under
  `src/`** (inbox #1095 in curly-rabbit).
- **The own-file rule also reaches vars and signals, and not constants** (inbox #1098 in
  curly-rabbit).
- **The five kinds under "Five kinds that look like restatement"** are the filer's proposal, which the
  first test audit's findings gave: the player named no rule and said only that tests restating code or
  settings are looked for (inbox #2103 in curly-dolphin), and each kind is a judgement the player
  decides. The filer's reading for each: a recording is replaced by the property it stood in for (a
  seed by a mocked city, inbox #2130 in calm-magpie), a single setting with a reason by the behavior or
  relationship the reason names, a reference copy stays where the module has no path without the
  optimization, an outside literal stays as written text, and an approved number stays as the
  behavior the player approved, read from the player's words that tests only restating numbers in
  tables can be removed (PLAYTEST-67). The route rig's recorded walk, which stays, is the player's
  choice and no proposal (inbox #2491 in mossy-lark).
- **A hand-in stays public, in a kept group**, a clock with a wall-clock default only tests replace
  included, open to the player's overturn: read strictly, the seam rule would rule those setters
  out and replace them with real time and short waits (minty-lemur #794; inbox #1095 in
  curly-rabbit).
- **The section "In Rust"**, but for tests that need no other part, which is the player's (inbox #2897 in
  calm-ibis): the plan of the move and the builder's reading of it.
- **The runner's class name, `TestRunner`**, is the builder's choice; the player's words ask for
  a class name so that the header is one line, and name none (inbox #1282 in grassy-trout).
