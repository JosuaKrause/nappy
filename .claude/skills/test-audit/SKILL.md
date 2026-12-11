---
name: test-audit
description: How to audit the tests — which change too often, which can be removed without losing coverage (unique or overlapping), which only restate code or settings — how each is measured with no coverage tool, the report's form and what a removal needs before it is made. Load this when asked to audit the tests, look for tests to prune, or judge whether a test is necessary.
---

# Auditing the tests

- **Three questions, put to every test under `tests/` and every `test_*` under `tools/`**: does it change often, could it go without losing coverage, does it only restate code or settings (inbox #2103 in curly-dolphin).
- **Churn is a count from `git log`, never a feeling**: `tools/test-churn.py` prints one for every test, paired with a module or not.
- **Coverage is judged by what a test can fail on**, by reading, and by mutation where reading does not settle it; the project has no coverage tool for GDScript.
- **Restatement is **writing-tests**' own list applied**, never a second list here.
- **Every finding says whether it rests on evidence or on judgement**, and the report is written outside the tracked files.
- **A removal is made after the report, in a reviewed pull request, with the evidence**; one marked judgement waits for the player.

The audit is asked for as a skill so it is repeated the same way (inbox #2104 in curly-dolphin). It audits; it edits no test (acting on the report is a later item).

## 1. Which tests change often

**A test is measured against the modules it tests** (inbox #2107 in curly-dolphin: how often a test changes, compared with how often the code it tests changes, and both changing often is a smell too). `tools/test-churn.py` counts, over the window, the commits touching each test file and the modules it is paired with, and prints a table for every test, most-changed first (`--help` has the flags and the pairing rules). So two runs agree:

- **The window is the last 90 days** (`--days`), read along main's first-parent line, so a pull request counts once whether it was squashed or merged with a merge commit.
- **A commit touching more than 50 files is left out of every count** (`--mass`): a rename or a formatting sweep says nothing about one test. The tool prints how many it left out.
- **A test is paired by name** (`tests/test_<x>.gd` with `src/**/<x>.gd`; a `tools/test_<x>.py` with `tools/<x>.py`, a plural read as its singular), **else by its header**: a combined suite says which modules it tests and why (**writing-tests**), and the tool reads the first header paragraph only, pairs a `.gd` suite only with `src/` modules, and counts the churn of the modules it finds together. A suite whose header names none is *unpaired*: its own churn is still printed, and it is read by hand. The pairing is printed beside each test; a wrong one is corrected in the report, not trusted.
- **"Often" is relative to the history**, the top tenth of each count (`--top`): test commits across all tests, test commits without the module across paired tests, module commits across paired modules. The tool prints the cutoffs it came to.
- **Three flags**: `often` (the test is in the top tenth, paired or not); `alone` (the test changed in a top-tenth number of commits that did not touch its modules); `both` (`often`, and its modules changed in a top-tenth number of commits too).

**The count flags; reading the diffs decides.** For each flagged test read the commits that touched it (`git log --first-parent -p -- <test>`) and say what the change was for: a new case for a new behavior is no smell; the module's internals, or a setting or table it restates (question 3), is. What a flag may mean, as readings: `alone` — the test reads something other than the modules it is paired with, or is badly formulated; `both` — the test is bound to the implementation rather than the behavior, or the modules are unsettled, and the report says which of the test or the code is what to fix (the test, when its changes follow the module's lines; the code, when the module's own changes are rewrites of one behavior).

**An unpaired suite is a finding of this skill's only when its `##` header gives no reason to combine modules**, the test **writing-tests** states for a suite that tests more than the one module it is named for. One whose header gives the reason is allowed, and is paired by hand to the modules it names.

## 2. Which tests can go without losing coverage

**A test is necessary when it fails on something no other test fails on, and overlapping when everything it fails on, another test also fails on.** There is no coverage tool, so:

- **Read what the test can fail on**: the behavior it asserts, through which methods, against which fake. Two tests that assert the same behavior of the same module are candidates; so is a test whose module another suite also drives for real (**writing-tests**: the real logic is checked once, in its own suite).
- **Settle a candidate by mutation, when reading does not.** In a detached worktree (`tools/agent-setup.sh --detach <sha> <name>`, never the main checkout), break the code the test is for in the smallest way that changes the behavior the test names (flip a comparison, return early, drop a call), then run the suites that could notice (`tools/test.sh <suite> …`). The candidate is unique if it fails and no other suite does; overlapping if another does too. Record the mutation, the suites run and which failed. **Undo each mutation before the next and before the worktree goes** (`git -C <worktree> checkout -- .`), since `tools/agent-setup.sh --remove <name>` refuses a checkout with a changed file and is never forced. A mutation is never committed.
- **Name what a removal would leave unchecked**, or say it leaves nothing. A suite's run time (`tests/suite_costs.txt`) says what a removal saves, never whether it is safe.

## 3. Which tests only restate code or settings

**The standard is **writing-tests**' (read it whole): a test that asserts a setting's value, asserts back what it just set, duplicates another, would pass with the code deleted, or builds a state the game cannot reach.** Apply it; do not copy it. What stays by that skill's own words is never a finding: the relationship tests between settings that encode a guarantee, the guards that a sweep was not vacuous, the defects **verify** names. A public member only the tests read is found by `tools/check_test_only_members.py`.

## The report

**One file, outside the repository's tracked files**: the main checkout's `.claude/briefs/designs/test-audit/<date>.md`. It opens with the window, the cutoffs and what the tool left out. Then, per question, a table with a row per finding: **file**, **test**, **evidence** (the counts, the diff read, the mutation and the suites that failed), **which churn flag** where it is one (and, for `both`, whether the test or the code is what to fix), and a **proposal**: keep, rewrite, merge or remove. Each finding is marked **evidence** (a measurement or a mutation shows it) or **judgement** (a reading shows it). Proposals to remove that rest on judgement are listed apart, since they are the player's to decide. It ends with what this skill did not cover or got wrong while it was followed.

## What a removal needs

- **The report's evidence for it**, in the pull request's record, so a later session finds the approach was tried.
- **A review**, as every pull request has (**pr-review**), and the suite still passing in CI.
- **The player's word, where the report marks it judgement.**
- **What the report said stays**: a relationship test, a guard against a vacuous sweep and a defect **verify** names are not removed because they look prunable (**writing-tests** says why).
- **A member only the removed test read** is dealt with as **writing-tests** says.

## Who does what

**A measuring step, then a judging step.** The churn table is Sonnet's (mapping a test to its modules, and telling noise from real churn, are judgements, **orchestrating**'s "Measure with interpretation"). Judging overlap and restatement across the suite is Opus's. The skill names no cadence: the audit runs when the player asks.

## Proposed, not asked for

These are the filer's and the builder's proposals and readings, not the player's words, and hold until the player corrects them:

- **The 90-day window** (the filer's, the downy-plover README) and **the top tenth as "often"** and **the 50-file cutoff** (the builder's); each is a number to overturn when the audit shows it flags too much or too little.
- **Pairing a test with its modules by name, else by its header**, and counting a combined suite's modules together (the builder's).
- **What the three flags mean**: that `alone` and `both` point to a badly formulated test, a test bound to the implementation or an unsettled module is the filer's reading of the player's words on churn (inbox #2107 in curly-dolphin), who said only that both changing often is a smell too.
- **That the audit repeats from the skill alone** is the filer's reading of inbox #2104 in curly-dolphin.
- **Mutation as the way overlap is settled**, from the record minty-quail-woolly-lark's hand mutation runs, and **the report's place** (the filer's).
- **The models**: Sonnet for the churn table and Opus for the judging (the filer's, with no row in the orchestrating table for the second).
