# The paperwork findings of the changes-requested reviews, Dec 4-10

Evidence for the lint checks of the queue entry golden-owl (`docs/todo/2026-12-10-golden-owl/`), from the player's note inbox #2106 in azure-stork. Evidence made 2026-12-10.

**The claim.** Of the 1,390 bullets in the changes-requested reviews on pull requests opened Dec 4-10, 573 are findings, and a deterministic script could catch 35 of them and flag candidates for 51 more; the other 487 need judgement. The five recurring checks the lint items build are the groups of `lint-candidates.json`, each with the ids it holds.

**Its limits.** The classification is judgement, not measurement: three Sonnet agents each read a third of the bullets and said, per bullet, whether it is a finding, its category, whether a script could catch it and the check. Nobody re-read a bullet, so a count is the reading's, and a "yes" says a check could be written, not that one exists. The reviews are the reviewers' text as posted; a bullet that names a commit or a branch names it as the reviewer wrote it.

**Source.** The review bodies of the changes-requested reviews on GitHub, read 2026-12-10. There is no source revision of the repository: the findings are about many heads. The `id` of a finding is its place among the 1,390 bullets, in the order they were gathered; the bullets that are not findings are not kept, so the ids have gaps.

**Files, and why each is kept.**
- `findings.json`: the 573 findings, each with its id, pull request number and title, the bullet's text, its category, whether a script could catch it (`yes`, `partly`, `no`) and the check that would. A builder of a lint item reads it for what the reviewers flagged. The 817 bullets that confirm something holds, or are a header or a verdict, are left out: they support no check.
- `lint-candidates.json`: the totals by category and by scriptability, and the five check groups with the ids each holds.

A group holds some findings that belong to another check than its name says (the group of paths holds findings about a missing "Proposed, not asked for" heading, for example); the `check` of each finding is the classifier's, and a builder reads it before taking a group's count as its check's.
