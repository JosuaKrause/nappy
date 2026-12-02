# calm-moose — A not-ready verdict on text alone does not count toward the rethink · 2026-12-02 · not from an entry

## What was asked

The player (inbox #1921 in cozy-tapir): if a review failed because of incorrect comments or
descriptions, the code part need not be rethought because of that. It was said after pull request
#1916 (the cyclist's refused ask) got its third *not ready* verdict, where the code and the test
held and only figures in the description, the record and a test comment were wrong, and the
orchestrator had posted the written rethink that **pr-review** asks for after three such verdicts.

## What was decided

`.claude/skills/pr-review/SKILL.md`, "Three verdicts of *not ready* mean the approach is
rethought", now counts a *not ready* verdict toward the three only when it has a finding on the code
or the tests. A verdict whose findings are all wrong text (a code or test comment, the description,
a record, a queue entry or review item, evidence prose, a doc sentence) does not count; one finding
on the code or the tests beside text findings makes it count as before. The verdict still blocks
the merge until the text is right. The reason: a wrong sentence is fixed by rewriting it, while the
rethink asks whether the approach is right, which a wrong sentence says nothing about.

The skill's one-line summary and its index line state the same. A search of `.claude/skills`,
`CLAUDE.md` and `tools/` found no other place that states the three-verdict rule.

## Open reading

"Text" is read as everything that says something without running: comments included, the test's
assertions and the code excluded. A finding that a comment is wrong because the code under it is
wrong is a finding on the code and counts. This line is the filer's reading, open to the player's
correction.
