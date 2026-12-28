---
name: writing-tests
description: How a test is written — a suite tests the one module it is named for and mocks every other real object, a test reaches the game the way the game does (methods and seams the game uses, game state through the game's writers, drawn art through an injected drawer), a realistic mock is made in two steps, which suites combine modules and why, and what a test holds and what holds nothing. Load this BEFORE writing or changing a test.
---

# Writing tests

- **A module's tests test only that module and build no real object they do not test: they mock it.** An exception gives its reason in the suite's header.
- **Only collaborators that do something are mocked**; plain values and data are built as they are.
- **A realistic mock is made in two steps**: build the real state and read off what the test uses, then commit only the mock.
- **A test never asserts what a setting is**; a relationship between settings that encodes a guarantee stays.
- **A recording of the code's own output, a setting kept for a reason, a copy of the code, an outside party's literal and a number the player approved** each get their own answer ("Five kinds that look like restatement").
- **A test holds nothing when** the game cannot reach its setup, it asserts back what it just set, it would pass with the code deleted, or another suite already holds the behavior.
- **A public member only tests read is deleted, or made internal when its own file uses it.** `tools/game.sh check` fails one that nothing but tests names; fix the member, never list it.
- **A test reads what it tests only through methods**, never another object's field.
- **A test reaches the game the way the game does**: through methods and seams the game itself uses; a private read is a sign to look again.
- **A mocked city for one specific interaction; a generated map for a realistic walk; a measurement across generated cities is no test; a failing seed is investigated, never swapped.**

Test what a screenshot cannot see, and screenshot what a test cannot judge. How a change is
verified (the commands, CI's kinds of pull request, the dev flags) is **verify**'s; where a part's
tests stand, what they may name and how its recordings work is **rust**'s; how a test is written is
this file's. **A suite** here is the tests of one module.

## A suite tests the one module it is named for

**A test builds no real object it does not test, it mocks it, and a module's test module tests
only that module: a hard rule, with an exception only for a stated good reason**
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
- **A fake answers from what the test sets and records what it is asked.** One that works an answer
  out is a second implementation.
- **Which map a test uses depends on what it checks** (inbox #1172 in gray-dolphin; inbox #2130 in
  calm-magpie). A test of one specific interaction between her and her surroundings, an edge case,
  uses a mocked city: the hand-drawn map built to the case, made as the realistic mock in two steps
  ("A realistic mock is made in two steps"), so no seed is searched for and a change to the generator
  cannot move the case; a seed pinned for what the generator happens to lay there is a recording of the generator ("Five kinds that look like restatement"). A test of a realistic walk uses a real generated map: it
  needs what only the generator guarantees (the whole street network the crowd's lanes run on, a
  home, calm ground).
  A suite that builds a city on either kind and is not a direct test of the city gives its reason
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
  reads goes internal or is kept with its reason (below). Nothing holds this: a `tests.rs` reaches
  private fields, so review reads for it.

**Responsibilities are combined only for a stated good reason** (inbox #1159 in gray-dolphin), such as a guarantee
that spans modules or the game's composition. The reason
is stated in the `//!` comment at the top of the suite's file, in words a reader can check, so a
combined suite without one reads as a suite to split. **Any suite that builds a real city and is not a
direct test of the city gives its reason** (inbox #1159 in gray-dolphin), in its header. Such suites
stand in the root, `the-game`, which alone may name several parts:

- **`game/crates/the-game/src/play/tests/chases.rs`** holds on the game's own crowd that the walker the
  crowd gives up is the one the man takes into his van, in the same coat: each case asks the manager, the
  events, her and the meter together.
- **`game/crates/the-game/src/play/tests/whole_days.rs`** holds what no part's own suite can, since the
  root alone asks it: a day's events are stepped once, and the next day begins with what the run keeps of
  this one.

**A test of the whole run plays its days with time actually advancing**: the game's composition is what
it tests. A version that only *plans* each day leaves the mobile one-shots unfinished and the whole
successor-and-scar chain untested while the test passes.

## A test reaches the game the way the game does

**A test reaches the game through what the game itself offers, methods and seams its own code
uses** (inbox #813 in curly-moose; minty-lemur #794). A private read is a sign to look again, not
a hard rule (inbox #1018 in brisk-ferret; "A suite tests the one module it is named for", above),
and reading only through methods is the paragraph above. **Test code is typed wherever the language
can type it, as the code it tests is, and a fake goes in through a public seam** (inbox #1280 in
olive-ferret): the trait in `ports`, or what the part is handed, so that nothing is weakened to make a
test work. **A function is not made `pub` for a test**: a `tests.rs` reaches private ones.

- **A seam is one the game itself uses** (minty-lemur #794; inbox #1095 in curly-rabbit). A member
  made public, or added, has a caller among the game's own classes or is a dependency the game's
  own code hands in (a hand-in, below). A public member only a test reads is not a seam, however
  it is named. Where the game has no reader, the test goes through what the game exposes: what is
  drawn, what a part answers, input and steps.
- **A suite drives a step by hand only where the step is the game's own**: the game
  calls exactly that step, so the two cannot drift.
- **A test writes game state through the game's own writer** (`RunState::add_scar()`,
  `Today::close_streets()`, an `EventPlan` handed to the day, and the like). State no
  game writer reaches alone is written through the game's accessors or the save's round trip
  (`to_data()`, `restore()`). This extends "A test whose setup the game cannot reach holds
  nothing" (below; inbox #1097 in curly-rabbit).
- **A holder of drawn art (a building's roof, an event's picture) is tested with an injected mock
  drawer that confirms every element is drawn** (inbox #1018 in brisk-ferret). Where the elements
  stand is tested apart, through the random draws as a function of the seed, and the general
  drawing code is not retested ("The real logic is checked once", above).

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

  Two that look prunable and are not: a **guard that a sweep was not vacuous** (`"there were cells
  to ask (%d)"`) is what stops a passing test from having checked nothing; an **ordering between two
  constants that encodes such a guarantee** survives every rebalance that respects it.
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
  module's design is suboptimal. Its line goes under `[kept]` in `tools/game_test_only_members.txt`
  with the reason. The rule also reaches a constant or a static with no use anywhere in the game,
  a constant nothing reads being the same dead weight.
- **A public function only its own file and the tests use is internal** (inbox #1098 in curly-rabbit): it
  is private or `pub(crate)`, and its tests check what the crate does from outside. A function stays `pub` only where
  nothing outside can confirm the behavior, with the reason written down on its `[kept]` line. The rule
  also reaches statics, and not constants, since a test
  reading a constant to assert a relationship is what this policy wants; a constant is flagged only
  when nothing in the game uses it, its own file included. Nothing holds this one: the check does not
  see it, so review reads for it.
- **A hand-in**, what hands a part what it depends on (a clock with a default included), stays `pub`
  under `[kept]` with that reason, since the game
  uses its default and a test hands in a fake (dependency injection, minty-lemur #794; mocking,
  inbox #1095 in curly-rabbit).
- **`tools/game.sh check` holds the rule on what only tests name.** A private or `pub(crate)` item that
  only tests use is dead code in the game's build, and fails on the compiler's warning. A `pub` item that
  nothing outside tests names fails `tools/lib_game_members.py`, unless
  `tools/game_test_only_members.txt` lists it. Its header says what it counts as naming an item, which
  is by name alone. What a builder does about it:
  - **A failure is answered by fixing the member, never by listing it**: it is deleted, its test handing
    in a fake or reading what the game shows. The list's other groups only shrink, and CI's `gates` job
    fails a line added to them.
  - **The pull request that fixes a member deletes its line**, which the check prints as a `REMOVE`
    line once the line is stale.
  - **A `[kept]` line carries its reason after the `#`**, and whether the reason holds (the
    player's exception, a hand-in, a line the check misreads) is the reviewer's to read. An item only
    something outside Rust calls by name is a false failure and goes there with that reason.
  - **What the check cannot see stays review's**: an item whose name the game uses for anything else
    (`rg -w NAME game/crates` finds its users), and a test of an unreachable setup.
- **A duplicate test is deleted** (inbox #1097 in curly-rabbit): the same behavior already tested by another suite
  is a second place to edit and no second chance to catch a bug. Search `game/crates/` for the behavior
  before writing a test, and if a suite holds it, extend that one.
- **An identity is not the property.** Asserting a relationship that is *true* but is not the
  condition the sentence beside it claims pins nothing.

## Five kinds that look like restatement

**A search for restatement finds five kinds that are neither a setting's bare value nor a relationship
between settings, and each is told apart by what it holds** (inbox #2103 in curly-dolphin, the test
audit's third question; the answer for each is the filer's, "Proposed, not asked for"). Each says what
the kind is, what it holds, what to write instead and, where the tree has one, an example.

- **Output recorded from the code and re-recorded holds only that nothing changed.** A golden file, a
  generated city pinned by a seed for what the generator happens to lay there:
  each is made by running the code and keeping what came out, so it passes on the code that made it,
  fails on every change to that code or to anything the code reads, and is cured by recording again,
  which no reader can tell from a defect hidden; a restatement doubles the work of a change
  (PLAYTEST-67). It says nothing about what the output is for. (The recorded walk of the route walk, the rig
  that walks a planned route, stays, the one
  recording kept by the player's choice: it is the only suite that notices a change in where events are placed, so it
  is re-recorded when placement changes on purpose until another suite notices that, and a walk run only now and
  then is no substitute, since it would be forgotten and never run; inbox #2491 in mossy-lark. No test of the
  game re-records such a walk: `game/crates/rigs` holds only walks of the old game, which are given where the
  events stand.) **Write the property the recording
  stood in for**: for a log, the lines the module under test writes for each event it handles and
  their order, leaving every other module's lines to its own suite; for a seed, the hand-drawn map
  built to the case, since a case that needs a seed to come out right is a case to mock ("Which map
  a test uses"; inbox #2130 in calm-magpie). **A recording the code does not make stays**: an old
  save kept on disk is input the game does not control, is never regenerated, and the loader must
  keep reading it; a recording of the old game is one of these, since the new code does not make it
  (**rust**, "Tests of a part, and recordings"). The test: if one command regenerates the file from the
  code and the test passes again, it is a recording.
- **A single setting kept for a written reason is no guarantee until the reason is tested.** The
  comment beside it says why the value matters, and the reason is true, but the check reads the
  setting back and compares it with the value: a deliberate change edits both, and a breach of the
  reason that leaves the value alone passes. It is no exception to "A test never asserts what a
  setting is" (PLAYTEST-67). **Write the check of what the reason names**, through the game: where the
  reason is that every screen shows the same slice of the city, so a screen-edge badge comes down at the
  same moment for everyone, the slice at several window sizes; or, where the reason is two settings
  kept in step, the relationship, naming both sides.
- **A copy of the code written out again, to check an optimization of it, restates the code unless it
  is independent.** A copy that follows the code whenever the code's behavior changes is two places to
  edit and checks nothing. It holds something only when all three hold: it is the unoptimized meaning,
  written apart from the code and kept among the fixtures with a header that says so; the test
  compares it with the optimized module over many inputs, exactly or within a stated tolerance where
  the optimization reorders arithmetic; and the module has no path without the optimization to compare
  against. **Where the module has such a path** (a switch, an uncached call), the test compares the
  two paths and the copy is deleted, since the real logic is checked once, in the real object's own
  suite (inbox #1156 in gray-dolphin).
- **A literal that an outside party reads holds the contract, not a setting.** A name a service
  receives, a file format on disk, a protocol: something outside the repository holds the literal, so
  changing it breaks that outside in a way no suite sees (a renamed GoatCounter event starts a new
  series on the page, `docs/TELEMETRY.md`; "telemetry" primarily means GoatCounter, azure-tapir #527).
  A search reads it as restatement and it is kept. **The literal is written in the test as text and
  never read from the constant that sends it**, since a check that reads the constant lowers its bar
  in step with it. *Example:* the GoatCounter names in `every_line_that_is_counted_has_its_name`
  (`game/crates/saves-and-counts/src/counter/tests.rs`).
- **A number the player approved after measuring it is guarded as the behavior they approved, never as
  the setting.** The player judged the number by playing it, so the builder cannot re-pick it, and a
  failing check says that the approved feel moved and the change goes back to the player. It is no
  exception to "A test never asserts what a setting is" (PLAYTEST-67): the check measures what the
  game does as the player met it (the seconds a walk takes, per answer, through the game's own walk),
  written as literals, with the player's statement cited in the test's doc comment (PLAYTEST-145 12).
  A number the builder chose, or one the player merely did not object to, is a setting, and one still
  being tuned is not approved yet. A test that only restates the approved number is removed like any
  restated table (PLAYTEST-67), so the number is never guarded as a setting. *Example:* the day-3 dog's chase in
  `the_lessons_dog_keeps_its_gold_timing` (`game/crates/an-event/src/that_chase/tests/walked.rs`),
  0.35s walking into it, 0.60s standing and 2.05s walking away, the lesson's own timing.

## In Rust

- **Where a module's tests stand, and what a part's tests may name, is rust's.** A test that uses only
  what a crate makes public stands in the crate's `tests/`, and one that needs a second part belongs to
  the root, `the-game`.
- **Two floats are compared with `==` where a recording is held to the bit**, and within a
  stated bound where the rule is about play.

## Proposed, not asked for

These rules above are the filer's or the orchestrator's proposals and readings, not the player's
words, and hold until the player corrects them. The citation is the player's word each one extends:

- **That a measurement across generated cities becomes a program of the game (the crate `rigs`) or a
  script under `tools/`**, the builder's choice per measurement, whose figures go to `docs/evidence/`
  (**session-captures**) when the placement, the generator or the setting it reads changes; the
  player said only that it is a measurement (inbox #2130 in calm-magpie).
- **That a sweep asserting an exact guarantee for every generated city stays a test**, in the
  generator's own suite, since it checks a rule exactly; the plainer alternative, that every check
  over generated cities leaves the suite, is not chosen (inbox #2130 in calm-magpie).
- **That a test of the whole run keeps its
  generated city**, since it tests the game's composition over a whole run, which a mocked city
  cannot play; what the rule changes for them is that a failing seed is investigated (inbox #2130 in
  calm-magpie).
- **A check whose subject is another object's answers moves to that object's suite** ("A suite
  tests the one module it is named for"), a reading of "only mock what you do not want to test"
  (inbox #1159 in gray-dolphin).
- **Driving a step by hand only where it is the game's own**: the orchestrator's reading of
  the speed the player wanted from the suites (inbox #1159 in gray-dolphin).
- **The drawn-art answer covers any holder whose drawing nothing in the game reads back**, the
  roof art and the event pictures it was first applied to among them: the player asked for it as a
  general statement on designing unit tests, and the filer reads it that way (inbox #1018 in
  brisk-ferret).
- **A suite says why it needs state only the game's accessors or the save's round trip reach**, in
  its header (the writer rule above); the filer's addition, beside inbox #1097 in curly-rabbit.
- **The reason for a combined suite, or for a real city, is stated in the file's `//!`
  comment** (inbox #1159 in gray-dolphin).
- **The test-only rule also reaches a constant or a static with no use anywhere in the
  game** (inbox #1095 in curly-rabbit).
- **The own-file rule also reaches statics, and not constants** (inbox #1098 in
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
- **A hand-in stays public, under `[kept]`**, a clock with a default only tests replace
  included, open to the player's overturn: read strictly, the seam rule would rule those
  out and replace them with real time and short waits (minty-lemur #794; inbox #1095 in
  curly-rabbit).
- **The section "In Rust"**: the plan of the move to Rust and the builder's reading of it.
