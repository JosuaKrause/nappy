priority: now

# downy-plover — A test audit, and the audit as a skill · filed 2026-12-10

**The player's words** (inbox #2103 in curly-dolphin; the playtest file is `docs/playtests/2026-12-10-curly-dolphin.md`), direct quote: "let's schedule a test audit. it should look at tests that change frequently which can be a smell that they're not well formulated. also look for tests that can be removed without losing coverage. are those necessary? are they testing something unique or are they overlapping? lastly, check for tests that only restate code or settings".

**Then, right after** (inbox #2104 in curly-dolphin), direct quote: "let's also make this a test audit skill".

**Then, about how churn is measured** (inbox #2107 in curly-dolphin; the part before the dash quotes the orchestrator's summary, the player's words are after it), direct quote: "how often a test changes, compared with how often the code it tests changes. -- if both change frequently that's a smell, too".

**Read as** (the filer's reading of #2107): churn has two smells. A test that changes while its module does not is badly formulated. A test and its module that both change often is a test bound to the implementation rather than to the behaviour, or a module that is itself unsettled. The skill and the audit measure both; the report names which of the two each finding is, and for the second says whether the test or the code is what to fix.

**Read as** (the filer's reading): three questions put to the whole suite, under `tests/` and the Python and shell tests under `tools/`:
1. Which tests change often? Frequent change is a smell that a test is badly formulated, so each is looked at for why it changes, against how often the module it tests changes: a test changing alone is one smell, a test and its module both changing often is another (inbox #2107 in curly-dolphin).
2. Which tests could be removed with nothing left unchecked? For each, is it necessary: does it test something no other test tests (unique), or does another test fail on everything it fails on (overlapping)?
3. Which tests only restate code or settings: assert a constant's value, a settings row, or code written out again?

And the method of the audit is written as a project skill, so the audit can be run again the same way. The skill is written first, the audit is run by following it, and what the run teaches goes back into the skill.

**What exists today** (searched: `tools/decisions.sh --in all audit`, `restate`, `coverage`, `mutation`, `prune`, `churn`).
- **An earlier audit of the same kind, narrower.** The player asked for an audit of the tests for checks that hold nothing (inbox #1097 in curly-rabbit). The record minty-quail-gentle-hare built the four kinds into **writing-tests** (a state only the test can create, a design decision read back, a check that cannot fail, a duplicate) and `tools/check_test_only_members.py`, and the records minty-quail-brisk-llama, minty-quail-dappled-plover and minty-quail-polite-yak removed the checks that held nothing from the city, route, event, scheduling, save, run, telemetry and screen suites. That audit was read by suite and by the four kinds. It did not look at change history, and it did not weigh overlap across suites as a whole.
- **What writing-tests already rules**: a test never asserts what a setting is (the kept relationship tests, a floor, a ramp, a derived number in step with its setting, stay); a check that asserts back what the test just set holds nothing; a duplicate test is deleted; a guard that a sweep was not vacuous, an ordering between constants that encodes a guarantee, and a defect **verify** names stay. The audit applies these rules to what remains and does not restate them.
- **No coverage tool for GDScript.** Nothing under `tools/` or `.github/` measures line or branch coverage of the game's code (the word's only hits are the crowd's own recipe coverage). "Without losing coverage" is therefore judged without one. Mutation has been used by hand (the record minty-quail-woolly-lark: "ten mutation runs", breaking the code and seeing which suites fail).
- **The suite's per-suite run times** are in `tests/suite_costs.txt` (`tools/test.sh --record-costs`); they say what a removal saves.
- **No earlier measurement of how often a test file changes** against how often the module it tests does.

**Order of the items** (the player's words ask for the skill; the order is the orchestrator's, who said work on how the project is worked on goes first):
1. `test-audit-skill.md`, the skill, with its row in `CLAUDE.md`.
2. `run-the-audit.md`, the audit by following the skill, a report and no edits.
3. `fold-the-first-run-into-the-skill.md`, what the run taught, into the skill.
4. `act-on-the-report.md`, the removals, merges and rewrites, in pull requests split by area.
5. `a-missing-rule-in-writing-tests.md`, only if the run finds one.

**Proposed, not asked for** (the filer's, open to the player's overturn):
- **The churn window**: the last 90 days of commits (the repository's history is a little over 100 days old), counted per test file against the commits that touch the module the test is named for. The alternative is the last 500 commits.
- **Models**: the skill is a Sonnet build with an Opus review, since it is a change to what a rule says. The audit needs judgement over a large suite, so it is Opus, with a Sonnet measuring step first that produces the churn table.
- **How "without losing coverage" is judged with no coverage tool**: by reading what each test can fail on and, where reading does not settle it, by mutation (break the code the test is for and see which suites fail); a test whose every failure another suite also catches is overlapping.
- **The report's place**: the main checkout's `.claude/briefs/designs/test-audit/`, a table per finding with the file, the test, the evidence and a proposal (keep, rewrite, merge or remove).
- **No cadence for the audit** (how often it runs, or a mark that sets it off) is proposed; the player has asked for none.
