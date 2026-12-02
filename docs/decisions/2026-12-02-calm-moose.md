# calm-moose — A not-ready verdict on text alone does not count toward the rethink · 2026-12-02 · not from an entry

## What was asked

The player (inbox #1921 in cozy-tapir): if a review failed because of incorrect comments or
descriptions, the code part need not be rethought because of that. It was said after pull request
#1916 (the cyclist's refused ask) got its third *not ready* verdict, where the code and the test
held and only figures in the description, the record and a test comment were wrong, and the
orchestrator had posted the written rethink that **pr-review** asks for after three such verdicts.

## What was decided

`.claude/skills/pr-review/SKILL.md`, "Three verdicts of *not ready* mean the approach is
rethought", counts a *not ready* verdict toward the three unless its findings are all wrong text
that describes work done in code or tests, which holds (a code or test comment, the description, the
pull request's record, its evidence prose, a doc sentence its change left false). On a pull request
whose work is text (a queue update, a skill, `CLAUDE.md`, a doc) a finding on that text is a finding
on the work and counts, or such a pull request could never reach a rethought approach. A comment
wrong because the code under it is wrong is a finding on the code and counts. The verdict still
blocks the merge until the text is right. The reason: a wrong sentence is fixed by rewriting it,
while the rethink asks whether the approach is right, which a wrong sentence says nothing about.

The skill's one-line summary and its index line state the same. A search of `.claude/skills`,
`CLAUDE.md` and `tools/` found no other place that states the three-verdict rule.

## The filer's readings

The player's words name comments and descriptions next to "the code part". That the rule also
covers records, evidence prose and doc sentences, that it applies only on a pull request whose work
is code or tests, and that a comment wrong because of its code counts as a code finding, are the
filer's readings, open to the player's correction.
