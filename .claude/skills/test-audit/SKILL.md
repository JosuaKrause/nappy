---
name: test-audit
description: How to audit the tests — which change too often, which can be removed without losing coverage (unique or overlapping), which only restate code or settings — how each is measured with no coverage tool, the report's form and what a removal needs before it is made. Load this when asked to audit the tests, look for tests to prune, or judge whether a test is necessary.
---

# Auditing the tests

- **Three questions, put to every test under `tests/` and every `test_*` under `tools/`**: does it change often, could it go without losing coverage, does it only restate code or settings (inbox #2103 in curly-dolphin).
- **Churn is a count from `git log`, never a feeling**: `tools/test-churn.py` prints one for every test, paired with a module or not.
- **Coverage is judged by what a test can fail on**, by reading, and by mutation where reading does not settle it; the project has no coverage tool for GDScript. **Unique and overlapping are relative to the suites that were run**, so a candidate found by reading, and every mutation no named suite fails, is run against the whole suite before it is called either.
- **Restatement is **writing-tests**' own list applied**, never a second list here.
- **Every finding says whether it rests on evidence or on judgement**, and the report is written outside the tracked files.
- **A removal is made after the report, in a reviewed pull request, with the evidence**; one marked judgement waits for the player, who is asked on the board. **A gap, a mutation the whole suite does not fail, is closed by a test in the suite of the module it breaks**, and is never a reason to assert a setting.

The audit is asked for as a skill so it is repeated the same way (inbox #2104 in curly-dolphin). It audits; it edits no test (acting on the report is a later item).

## 1. Which tests change often

**A test is measured against the modules it tests** (inbox #2107 in curly-dolphin: how often a test changes, compared with how often the code it tests changes, and both changing often is a smell too). `tools/test-churn.py` counts, over the window, the commits touching each test file and the modules it is paired with, and prints a table for every test, most-changed first (`--help` has the flags and the pairing rules). So two runs agree:

- **The window is the last 90 days** (`--days`), read along main's first-parent line, so a pull request counts once whether it was squashed or merged with a merge commit.
- **A commit touching more than 50 files is left out of every count** (`--mass`): a rename or a formatting sweep says nothing about one test. The tool prints how many it left out.
- **A test is paired by name** (`tests/test_<x>.gd` with `src/**/<x>.gd`; a `tools/test_<x>.py` with `tools/<x>.py`, a plural read as its singular), **else by its header**: a combined suite says which modules it tests and why (**writing-tests**), and the tool reads the first header paragraph only, pairs a `.gd` suite only with `src/` modules, and counts the churn of the modules it finds together. A suite whose header names none is *unpaired*: its own churn is still printed, and it is read by hand. The pairing is printed beside each test; a wrong one is corrected in the report, not trusted.
- **"Often" is relative to the history**, the top tenth of each count (`--top`): test commits across all tests, test commits without the module across paired tests, module commits across paired modules. The tool prints the cutoffs it came to.
- **Three flags**: `often` (the test is in the top tenth, paired or not); `alone` (the test changed in a top-tenth number of commits that did not touch its modules); `both` (`often`, and its modules changed in a top-tenth number of commits too).

**The count flags; reading the diffs decides.** For each flagged test read the commits that touched it (`git log --first-parent -p -- <test>`) and say what the change was for: a new case for a new behavior is no smell; the module's internals, or a setting or table it restates (question 3), is. What a flag may mean, as readings: `alone` — the test reads something other than the modules it is paired with, or is badly formulated; `both` — the test is bound to the implementation rather than the behavior, or the modules are unsettled, and the report says which of the test or the code is what to fix (the test, when its changes follow the module's lines; the code, when the module's own changes are rewrites of one behavior).

**Read every diff, and say what a count is made of.** A flag is a count, and a count can be one event:

- **A finished programme dominates the count.** Name any programme that touched the tests in the window (by its record name in its commit subjects: a conversion of every suite, a rename series) and recount without it, or start the window after it closes. `--mass` leaves out only a commit of more than 50 files, so a programme made of small commits stays in every count, and the `alone` and `both` flags then measure the programme, not a badly formulated test.
- **Read every diff of a flagged test, not a sample** (`git log --first-parent -p -- <test>`), and put each commit in a class: the programme, a sweep (a few lines in each of many tests), a new case, a seed or golden edited in place, other. A reading that says a test restates a number **quotes the diff line it rests on**, since a reading from the name of a constant is often wrong (a test that reads a setting to check a relationship between settings is **writing-tests**' kept kind).
- **A pinned seed or a recorded golden re-picked when the generator changes** is a live cause of `alone`, beside a number the test restates. The remedy is **writing-tests**' hand-drawn map for a specific interaction. **Read the pull request body of every seed change**: a re-pick whose body says the old seed failed, or that a floor fell short by one seed's noise, is a finding of its own (**writing-tests**: a failing seed is investigated, never swapped).
- **`both` has a third answer, neither**: a module that grows by additions (a composition root or a hub that changes with every feature), or a programme. "The code is what to fix" holds only for a module whose commits rewrite one behavior again and again, measured by its added lines against its deleted lines and by the commits that look like rewrites.
- **A combined suite can drift under a header that claims less than the file holds.** The header test finds a missing reason, not a header that names one subject over a file that tests several; compare the header's claim with the sections the file tests.
- **A hand count disagrees with the table's.** `git log -- <test>` keeps the mass commits the tool leaves out, and a count made with `--diff-merges=first-parent` is inflated several times over; the flags that suit reading a diff (`--first-parent -p`) are never used for a count, and the table's counts are the audit's. The table's labels are the three flags and *unpaired*, and a report recomputes any other label from the counts.

**An unpaired suite is a finding of this skill's only when its `##` header gives no reason to combine modules**, the test **writing-tests** states for a suite that tests more than the one module it is named for. One whose header gives the reason is allowed, and is paired by hand to the modules it names.

## 2. Which tests can go without losing coverage

**A test is necessary when it fails on something no other test fails on, and overlapping when everything it fails on, another test also fails on.** Both are relative to the suites that were run, and there is no coverage tool, so:

- **Read what the test can fail on**: the behavior it asserts, through which methods, against which fake. Two tests that assert the same behavior of the same module are candidates; so is a test whose module another suite also drives for real (**writing-tests**: the real logic is checked once, in its own suite). **Twins named by reading are often wrong**, in both directions: a suite named as the one that also catches a mutation often does not, and a suite nobody named does (the golden-walk suite `tests/test_route_rig.gd` notices any change of placement or density). Reading proposes; the measurement decides.
- **Settle a candidate by mutation, when reading does not.** In a detached worktree (`tools/agent-setup.sh --detach <sha> <name>`, never the main checkout), break the code the test is for in the smallest way that changes the behavior the test names (flip a comparison, return early, drop a call), then run the suites that could notice (`tools/test.sh <suite> …`). Record the mutation, the suites run and which failed. **Undo each mutation before the next and before the worktree goes** (`git -C <worktree> checkout -- .`), since `tools/agent-setup.sh --remove <name>` refuses a checkout with a changed file and is never forced. A mutation is never committed.
- **Every mutation has one of three outcomes, established in this order.** *Caught by the suites named for it*, which is where reading said it would be. *Caught elsewhere*, found by running the **whole suite** on what the named suites did not fail. *Caught by none*, a **gap**. A mutation the named suites do not fail is a survivor, neither unique nor overlapping, and a gap only after the whole-suite run. The candidate is unique only in the whole suite, where no other suite fails; it is overlapping as soon as another suite fails on every mutation the candidate fails on, since a wider run only adds catchers.
- **A mutation that breaks a whole feature is no evidence of overlap.** A co-failure counts as overlap only where the mutation fails few tests; a candidate pair is split by a second mutation aimed at what one of the two claims alone, and a pair neither splits is the overlap.
- **Name what a removal would leave unchecked**, or say it leaves nothing. A suite's run time (`tests/suite_costs.txt`, which lags the suites and is refreshed by CI) says what a removal saves, never whether it is safe.

**What a mutation's survivor is, by class**, so the report says which it is:

- **A one-sided check**: a `>=` guard on a count cannot see an overcount, and a rig that asserts only a lower bound is read as such.
- **A constant read by the test that checks it**: a check such as `reachable >= ClosurePlanner.MIN_CALM_AREAS_REACHABLE` lowers the bar in step with the code, so it cannot fail when the constant is mutated. It is a gap in the guarantee the constant stands for, closed by a test of the guarantee in the module's own suite that writes the number as a literal inside a behavioral check of what the module refuses, as `tests/test_closure_planner.gd` does. That literal is not "asserting what a setting is": the check is of the refusal, and the number only says where it falls.
- **A relation between constants changed together**: a relation test cannot tell a changed constant from a changed contract, and a mutation that moves one side of a kept relationship to a value that still satisfies it survives by design.
- **A setting's value**: a mutation of a setting survives, because **writing-tests** says no test asserts what a setting is. It is a gap only where it breaks a relationship between settings that a kept test should hold (one setting that must stay below another), and is otherwise listed as correct to survive.
- **A path no caller takes**: a mutation of a parameter or a cap that no `src/` caller passes, only tests, is a test gap with no player-visible effect today, and is said so.
- **A crash is not a check**: a mutation that fails a suite by a script error is listed apart from one that fails a check.

**A gap is closed by a test in the suite of the module it breaks**, built to **writing-tests** (the smallest case on a small built map, never the generator), which fails with the mutation and passes without it, and each gap closed is shown that way. A survivor that is argued not to be a gap says why, and its reason is the record's. A setting-value survivor that breaks no relationship is no gap and stays untested; one that breaks a relationship is closed by the relationship test.

**How a mutation run is driven.** A whole audit is hundreds of runs, so it is a script, and the script owes:

- **A resumable process** that skips mutations already recorded, since a run can be stopped by a time limit with a mutation still applied. It **reverts at its start as well as its end** (`git checkout -- .`, which reaches `tools/` as well as `src/`) and checks that each mutation text occurs once **and that the file still parses** after it.
- **One process per suite, or a runner that names the suite**: the sharded `tools/test.sh` prints each `FAIL` line with the file name of the suite whose check failed (`FAIL  test_run_flow.gd: message`) but no output until its shards end, so a whole-suite run with several failing mutations is attributed from its `FAIL` lines. A failure maps to a test function only through its message; a check in a shared helper names the helper, so overlap is measured per test function and a helper's checks count once for each test that calls it. A suite whose tests are in a rig file (the crowd's `crowd_rig.gd`) is read by its rig function.
- **An attribution step that bounds its input**: a message cut to 1500 characters before it is matched, since a regular expression over an unbounded failure message (a whole recording) can hang.
- **A wait only for runs of its own worktree**, letting one other Godot run beside it, and a first run in a fresh worktree that imports the project.
- **Groups of independent mutations for the whole-suite run of survivors**, with the masking caveat said (one failure hides another it shares a test with), and a sampling rule that prefers mutations the cheap suites can see. A run takes hours on a machine shared with other agents' Godot runs; the report says what it cost.
- **The skills that govern a mutated file are read first**: an edit-tool change of `src/` meets the rules hook even in a throwaway worktree and for a change undone a minute later, and a change by shell skips the hook but not the reading. A file whose skills were not read is left out of the run.
- **A harness is typed into the script that runs it**: the REPL cannot evaluate a saved file of code.

## 3. Which tests only restate code or settings

**The standard is **writing-tests**' (read it whole): a test that asserts a setting's value, asserts back what it just set, duplicates another, would pass with the code deleted, or builds a state the game cannot reach.** Apply it; do not copy it. What stays by that skill's own words is never a finding: the relationship tests between settings that encode a guarantee, the guards that a sweep was not vacuous, the defects **verify** names. A public member only the tests read is found by `tools/check_test_only_members.py`.

**The search is part of the audit**, as **writing-tests** gives one for private reads. Over `tests/`, leaving the probes out: `t.check` lines that compare a class constant with `==` to a literal, or give `close_to` a constant and a literal; the reads of `ProjectSettings.get_setting`, `Engine.` and `project.godot`; checks that call a catalogue's rows (`Shipped.rows()`, `EventCatalogue`, `.row()`) against a literal; helpers named `_expected_*` or `_reference_*`, and `tests/fixtures/`; the recorded output and the seed constants that were re-picked in the churn window; and `assert*(module.CONST, <literal>)` in a `tools/test_*.py`. A line a search finds is read before it is a finding, and a check that compares a constant with another constant, or one setting with another, is a relationship.

**Kinds that look like restatement and are not named by **writing-tests**, each reported as a finding marked judgement, never removed on the audit's say** (the rule is **writing-tests**', and its own entry decides them):

- **Output recorded from the code and re-recorded**: a run-log baseline, a recorded walk, a pinned seed. It holds only that nothing changed, and is the most common restatement by churn.
- **A single setting with a written reason** (a setting the test holds because the code's comment says why), which is neither a relationship nor a bare value.
- **A reference copy of the code written out to check an optimization** of it.
- **A literal that is an external contract**, such as the names GoatCounter receives, which a search reads as restatement.
- **A number the player approved after measuring it** (a feel, such as a dog's timing), which a test may guard.

## The report

**Outside the repository's tracked files**: the main checkout's `.claude/briefs/designs/test-audit/`, as `<date>.md`, or, for an audit split by area or by question, one file for each (`overlap-<area>.md` and one for the churn) beside a folder of each part's results. A sub-agent that is not told where to write returns its report as its final message, and the session that briefed it writes the file. Each file opens with the window, the cutoffs and what the tool left out. Then, per question, a table with a row per finding: **file**, **test**, **evidence** (the counts, the diff read, the mutation and the suites that failed), **which churn flag** where it is one (and, for `both`, whether the test or the code is what to fix), and a **proposal**: keep, rewrite, merge or remove. Each finding is marked **evidence** (a measurement or a mutation shows it) or **judgement** (a reading shows it). Proposals to remove that rest on judgement are listed apart, since they are the player's to decide. The overlap files add the mutation's outcome (the three above), the suites run and, for a gap, the test proposed to close it. Every file ends with what this skill did not cover or got wrong while it was followed.

## What a removal needs

- **The report's evidence for it**, in the pull request's record, so a later session finds the approach was tried.
- **A review**, as every pull request has (**pr-review**), and the suite still passing in CI.
- **The player's word, where the report marks it judgement**, asked on the board (**board**) with the findings and a pick. The player's yes to removing the crowd's duplicated checks (inbox #2145 in spry-panda) is an example of such a question answered.
- **What the report said stays**: a relationship test, a guard against a vacuous sweep and a defect **verify** names are not removed because they look prunable (**writing-tests** says why).
- **A member only the removed test read** is dealt with as **writing-tests** says.

## Who does what

**A measuring step, then a judging step.** The churn table is Sonnet's (mapping a test to its modules, and telling noise from real churn, are judgements, **orchestrating**'s "Measure with interpretation"). Judging overlap and restatement across the suite is Opus's, with Sonnet helpers (**orchestrating**'s limits for a parent's helpers) for the proposal of the suites that could also fail on a mutation, which reading gets wrong often enough that the whole-suite run decides. The skill names no cadence: the audit runs when the player asks.

## Proposed, not asked for

These are the filer's and the builder's proposals and readings, not the player's words, and hold until the player corrects them:

- **The 90-day window** (the filer's, the downy-plover README) and **the top tenth as "often"** and **the 50-file cutoff** (the builder's); each is a number to overturn when the audit shows it flags too much or too little.
- **Pairing a test with its modules by name, else by its header**, and counting a combined suite's modules together (the builder's).
- **What the three flags mean**: that `alone` and `both` point to a badly formulated test, a test bound to the implementation or an unsettled module is the filer's reading of the player's words on churn (inbox #2107 in curly-dolphin), who said only that both changing often is a smell too.
- **That the audit repeats from the skill alone** is the filer's reading of inbox #2104 in curly-dolphin.
- **Mutation as the way overlap is settled**, from the record minty-quail-woolly-lark's hand mutation runs, and **the report's place** (the filer's).
- **What the first run's readings added**, every one the builder's and written from the audit's own reports (the player said only that the audit is repeatable from the skill alone, inbox #2104 in curly-dolphin): that a finished programme is recounted around; that every diff of a flagged test is read and a reading quotes its line; that a re-picked seed is a cause of `alone` and the body of a seed change's pull request is read; that `both` has the answer *neither*; that a combined suite's header is compared with the file; that a hand count is not made with the reading flags and the labels are the three flags and *unpaired*; that twins named by reading are often wrong and measurement decides; the three outcomes of a mutation, the order they are established in, and unique only in the whole suite; that a co-failure counts only where few tests fail and a pair is split by a second mutation; the classes of survivor; that a gap is closed in the module's own suite and a setting-value survivor that breaks no relationship stays untested; the driver's duties; the question-3 search and the five kinds of restatement `writing-tests` does not name; the Sonnet helpers that propose twins; the report's per-area form; and the board route for a judgement removal, with, as the builder's reading of one answer to one pick, that the copy a skill names is the one that stays (the crowd-traffic skill names `tests/test_tuning_fairness.gd`) and that the mutations which failed the removed copy are run again against the copy kept.
- **The models**: Sonnet for the churn table and Opus for the judging (the filer's, with no row in the orchestrating table for the second).
