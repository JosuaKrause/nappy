---
name: test-audit
description: How to audit the tests — which change too often, which can be removed without losing coverage (unique or overlapping), which only restate code or settings — how each is measured with no coverage tool, the report's form and what a removal needs before it is made. Load this when asked to audit the tests, look for tests to prune, or judge whether a test is necessary.
---

# Auditing the tests

- **Three questions, put to every test under `tests/` and every `test_*` under `tools/`**: does it change often, could it go without losing coverage, does it only restate code or settings (inbox #2103 in curly-dolphin).
- **Churn is a count from `git log`, never a feeling**: `tools/test-churn.py`, the last 90 days, a change often being 5 commits.
- **Coverage is judged by what a test can fail on**, by reading, and by mutation where reading does not settle it; the project has no coverage tool for GDScript.
- **Restatement is **writing-tests**' own list applied**, never a second list here.
- **Every finding says whether it rests on evidence or on judgement**, and the report is written outside the tracked files.
- **A removal is made after the report, in a reviewed pull request, with the evidence**; one marked judgement waits for the player.

**Why a skill:** the audit is repeated by whoever picks it up cold, and a window, a count and a threshold chosen afresh each time make two runs disagree (inbox #2104 in curly-dolphin). It audits; it edits no test (acting on the report is a later item).

## 1. Which tests change often

**A test is measured against the module it is named for** (inbox #2107 in curly-dolphin). `tools/test-churn.py` counts, over the window, the non-merge commits touching each test file and each module, and prints a table, worst first (`--help` has the flags). Its rules, so two runs agree:

- **The window is the last 90 days** (`--days`); the history is squash-merged, so a commit is a pull request.
- **A commit touching more than 50 files is left out of every count**: a rename or a formatting sweep says nothing about one test. The tool prints how many it left out.
- **A test and its module are paired by name** (`tests/test_<x>.gd` and `src/**/<x>.gd`; a `tools/test_<x>.py` and `tools/<x>.py`). One it cannot pair is unmapped and is read by hand: a suite named for no module is itself a finding, since a suite tests the one module it is named for (**writing-tests**).
- **Two smells, each a count against `--often`** (5 commits, a change a fortnight):
  - **`alone`**: the test changed in that many commits that did not touch its module. The test is badly formulated, or it reads something other than the module it is named for.
  - **`both`**: the test and its module each changed that often. The test is bound to the implementation rather than the behavior, or the module is unsettled.

**The count flags; reading the diffs decides.** A count cannot tell a test that is badly formulated from one that is the only place a rule is kept up to date. For each flagged test read the commits that touched it (`git log --follow -p -- <test>`) and say which it is: it changed for a reason of its own (a new case for a new behavior is not a smell), for the module's internals (the first smell), or for a setting or a table it restates (that is question 3). For `both`, say whether the test or the code is what to fix: the test, when its changes follow the module's lines; the code, when the module's own changes are rewrites of one behavior.

## 2. Which tests can go without losing coverage

**A test is necessary when it fails on something no other test fails on, and overlapping when everything it fails on, another test also fails on.** There is no coverage tool, so:

- **Read what the test can fail on**: the behavior it asserts, through which methods, against which fake. Two tests that assert the same behavior of the same module are candidates; so is a test whose module another suite also drives for real (**writing-tests**: the real logic is checked once, in its own suite).
- **Settle a candidate by mutation, when reading does not.** In a detached worktree (`tools/agent-setup.sh --detach <sha> <name>`, never the main checkout), break the code the test is for in the smallest way that changes the behavior the test names (flip a comparison, return early, drop a call), then run the suites that could notice (`tools/test.sh <suite> …`). The candidate is unique if it fails and no other suite does; overlapping if another does too. Record the mutation, the suites run and which failed. A mutation is never committed, and the worktree is retired after.
- **Name what a removal would leave unchecked**, or say it leaves nothing. A suite's run time (`tests/suite_costs.txt`) says what a removal saves, never whether it is safe.

## 3. Which tests only restate code or settings

**The standard is **writing-tests**' (read it whole): a test that asserts a setting's value, asserts back what it just set, duplicates another, would pass with the code deleted, or builds a state the game cannot reach.** Apply it; do not copy it. What stays by that skill's own words is never a finding: the relationship tests between settings that encode a guarantee, the guards that a sweep was not vacuous, the defects **verify** names. A public member only the tests read is found by `tools/check_test_only_members.py`.

## The report

**One file, outside the repository's tracked files**: the main checkout's `.claude/briefs/designs/test-audit/<date>.md`. It opens with the window, the thresholds and what the tool left out. Then, per question, a table with a row per finding: **file**, **test**, **evidence** (the counts, the diff read, the mutation and the suites that failed), **which churn smell** where it is one (and, for `both`, whether the test or the code is what to fix), and a **proposal**: keep, rewrite, merge or remove. Each finding is marked **evidence** (a measurement or a mutation shows it) or **judgement** (a reading shows it). Proposals to remove that rest on judgement are listed apart, since they are the player's to decide. It ends with what this skill did not cover or got wrong while it was followed.

## What a removal needs

- **The report's evidence for it**, in the pull request's record, so a later session finds the approach was tried.
- **A review**, as every pull request has (**pr-review**), and the suite still passing in CI.
- **The player's word, where the report marks it judgement.**
- **What the report said stays**: a relationship test, a guard against a vacuous sweep and a defect **verify** names are not removed because they look prunable (**writing-tests** says why).
- **A member only the removed test read** is dealt with as **writing-tests** says.

## Who does what

**A measuring step, then a judging step** (the filer's proposal, open to the player's overturn). The churn table is Sonnet's (mapping a test to the module it tests, and telling noise from real churn, are judgements, **orchestrating**'s "Measure with interpretation"). Judging overlap and restatement across the suite is Opus's. The skill names no cadence: the audit runs when the player asks.
