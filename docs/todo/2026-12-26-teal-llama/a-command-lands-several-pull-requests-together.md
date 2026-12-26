# A command lands several pull requests together

**What the player asks:** several ready pull requests are merged into one another, that commit gets the tests once and goes into `main` (inbox #2893 in plush-hedgehog).

**Proposed, not asked for** (all open to the player's overturn):

- One command takes a list of pull requests, each approved at its present head, puts them one after the other onto a branch from `main`, opens one roll-up pull request that names them, asks for its tests once and lands it.
- `main`'s history keeps one commit for each pull request with its own title and text, since a record, a release note and a search for a fault go by them. What the repository allows (squash, rebase, merge commits; the ruleset) is read first and no setting is changed; if the aim needs one, the work stops and says which.
- What may go together: approved at the head that goes in, and no conflict with `main` or with each other. One that conflicts is left out and named, never resolved by the tool. For a fault in the run there is a said way to find the pull request that causes it and take it out (the runs of the suites it touches first), without a run for each.
- The approval the ruleset asks of the roll-up is a reviewer's short check that the branch is the sum of approved heads and nothing else, by a comparison the tool prints, with no identity approving its own work.
- Each pull request that went in is closed with a line that says where, its branch is retired by the pruning tool as a merged one, its inbox notes are closed (its "Filed from" lines) and its queue checks, those that read a description and labels among them, hold for each.
- A roll-up is made when two or more are ready at the same time; a single one lands as it does today; what waits is never held back more than the length of one run.
- The texts that speak of merging (**committing**, **pr-review**, **orchestrating**, **using-tools**) say it, and the tool has tests that need no GitHub, as its neighbors do.

**Built when:** two approved pull requests go into `main` with one test run for both, each still named in `main`'s history, and the skills say when a roll-up is made.
