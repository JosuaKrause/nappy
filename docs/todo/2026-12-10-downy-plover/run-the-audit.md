# Run the audit by following the skill: a report, and no edits

**Asked** (inbox #2103 in curly-dolphin): the audit itself. **Waits on** `test-audit-skill.md` of this entry: it is run by following the skill, step by step.

No test, no source file and no tracked doc is edited. The output is the report the skill's form gives, written to the main checkout's `.claude/briefs/designs/test-audit/` (untracked), with a table per finding (file, test, evidence, proposal: keep, rewrite, merge or remove) for each of the three questions:
- **Churn.** Per test file, the commits touching it over the skill's window against the commits touching the module it tests; the files where the test moves and its module does not, each looked at for why (a number it restates, a fixture it rebuilds, a read of something private), and the files where the test and its module both change often (inbox #2107 in curly-dolphin), each looked at for whether the test is bound to the implementation rather than the behaviour or the module is unsettled. Each churn finding says which of the two smells it is, and for the second says whether the test or the code is what to fix.
- **Overlap.** The tests whose failure set is contained in another's, found by reading and by mutation; each judged necessary or not, unique or overlapping.
- **Restatement.** The tests that assert a constant's value, a settings row, or code written out again, against what **writing-tests** rules.

Every proposal says whether it rests on evidence or on judgement. A proposal to remove a test marked judgement is the player's to decide, so the report lists those apart. The filer proposes Sonnet for the churn table, under the orchestrating table's "Measure with interpretation" row (mapping a test to its module and telling noise from real churn are judgements), and Opus for the judging; open to the player's overturn.

The report names anything the skill did not cover or got wrong while it was followed; that is what `fold-the-first-run-into-the-skill.md` writes back.
