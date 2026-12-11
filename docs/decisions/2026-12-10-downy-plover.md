# downy-plover — The test-audit skill and its churn tool · 2026-12-10

The first item of the entry: the audit's method written down once, as the project skill `.claude/skills/test-audit/SKILL.md`, with its row in `CLAUDE.md`'s table of skills invoked at a moment (inbox #2104 in curly-dolphin).

**Built.** The skill (the three questions, how each is measured, the report's form and place, what a removal needs, who does what, no cadence) and `tools/test-churn.py`, the churn table: commits per test file against commits per module over a window, paired by name, with its `--help`, its unit test, its entry in `tools/pycheck.sh` and `tools/test_cli_help.py` and its row in the using-tools catalogue.

**Choices the player's words left open** (the filer's proposals, open to overturn): the window is the last 90 days and a change "often" is 5 commits in it; a commit touching more than 50 files is left out as a rename or sweep; the two churn smells are `alone` (5 or more test commits without the module) and `both` (5 or more on each side), read from inbox #2107 in curly-dolphin. The tool counts squash-merged commits, follows no renames, and pairs a test with its module by file name alone. Run once on this history it flags most large suites, because a suite changes in many pull requests for reasons of its own, so the skill makes the count a flag and the reading of the diffs the finding.

**Rejected.** A last-500-commits window (the history is a little over 100 days old, so a date is clearer); a coverage tool (none exists for GDScript, so overlap is read and mutated); copying writing-tests' list of what holds nothing into the skill (it points there).

**No check lists the skills on disk.** `tools/test_rules_hooks.sh` compares the path table with the hook's rows only, and the skill's own path has no row, so none is added. The Codex mirror under `.agents/skills` is frozen and untouched.
