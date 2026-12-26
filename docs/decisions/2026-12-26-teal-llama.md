# teal-llama — Several ready pull requests go into main together, with one test run · 2026-12-26

**The player's words** (`docs/playtests/2026-12-26-plush-hedgehog.md`), direct quotes: "You can also do rollup prs where if multiple prs are ready they get merged together into each other and then that commit gets CI and merged into main. That reduces the number of main CIs" (inbox #2893 in plush-hedgehog); "use roll ups to merge rust rewrite prs together to avoid ci delays. also use roll ups in general, oo" (inbox #2893 in plush-hedgehog).

**Built.** `tools/rollup.py`, with four commands. `make` puts the approved head of each pull request onto `main` as one merge after the other, opens one pull request for them and asks for its tests once. `check` makes the same merges again and compares, for the reviewer who approves it. `land` turns auto-merge on, waits for the merge and watches the parts meanwhile. `finish` closes the parts once the rollup has merged, closes the inbox notes they file and retires their branches. `tools/prune-merged.sh` learned `--in-rollup`, which takes a closed pull request for a merged one when its head is in the history the rollup merged. `tools/release-notes.py` gives each part of a rollup its own line. How it is used is in **committing** (`references/rollups.md`) and **pr-review**.

**The first rollup, by hand, was the model** (#2904, three parts). The tool's `check` reads it, makes its three merges again and ends at the tree b4b708bcd5aec669890146bd862c2c98874ac275, the one its reviewer had worked out by hand, and lists the same six files that more than one part changed. It says no to one thing: the description is not the one the tool would write.

**What `main` keeps, and the aim that needs a setting.** The aim was one commit in `main` for each part, with its own title and text. Read on 2026-12-26: the repository allows squash merges alone (`allow_squash_merge` on, `allow_merge_commit` and `allow_rebase_merge` off), while both rulesets would let all three through. So a rollup is one commit.

| Way | What decided |
|---|---|
| **one squashed commit whose message holds each part's title and description** | works with the settings as they are; a search of the log for a number or a word finds the part, and the release notes read the table in it |
| a rebase merge, which puts one commit for each part on `main` | the aim in full, and it needs the setting "Allow rebase merging", which is the player's; the branch would then hold one squashed commit for each part in place of the merges, and only the last of them would have a run of its own |
| a merge commit | needs "Allow merge commits", and brings every work-in-progress commit of every branch into `main` |

**GitHub wraps a squash's message at 72 characters**, table rows included, which showed only in the commit of #2904: the first reader of the table took it line by line and found nothing there. It is read across line breaks now.

**Merges and not squashes on the rollup's branch**: the approved commit is then in the branch's history, so git itself proves what went in, for the reviewer, for retiring the branch and for a bisection along the merges, which finds the part that breaks a suite on a builder's machine in one try for two parts and three for eight.

**Made as objects, with no checkout** (`git merge-tree`, `git commit-tree`, a push by hash): nothing is left to clean up, and no builder's worktree is in the way.

**The parts' own checks.** CI reads a pull request's files, description and labels, and on the rollup it sees all of them at once, where one part's `No queue item:` line would cover another part that lacks one. So `make` and `check` run those checks on each part alone, with its own description. `tools/test_rollup.py` fails when `ci.yml` has such a check the tool lacks. The rollup carries `fable-only` when a part does, put on as it is opened, before the tests are asked for.

**A part goes into `main`, not into the rollup's branch**, the move to Rust included, where up to eight go in at a time. The ruleset that asks for an approval and dismisses it on a push guards `main` alone, so on a rollup's branch an approval would guard nothing; and a part merged there already has to be taken back out when it is the faulty one. What speaks for the other way is that GitHub would show the parts as merged. It stays possible, since nothing in the tool or the workflow forbids a branch of that kind; on either way the parts themselves start no run.

**A part taken back between the opening and the merge.** That is about an hour, and in it the player can close a part they do not want after all. The first version turned auto-merge on at the opening and its check did not look at whether a part was still open; the review of #2910 found that such a part would have gone in.

| Way | What decided |
|---|---|
| auto-merge turned on once the check says yes | the rest of the run is still ahead then, and nobody looks |
| no auto-merge; a tool waits for the tests, looks once more and merges | the shortest gap, and against the player's words that no wait is held just to trigger a merge (inbox #1068 in gentle-walrus) |
| **auto-merge, on only while `land` waits for the merge and looks at every part** | the wait is the one that confirms a merge anyway. One read of GitHub every 20 seconds covers all the parts; when one is no longer fit, or the wait ends without a merge, auto-merge is turned off |

Two gaps are left: the up to 20 seconds between two looks, where `finish` names a part that was closed before the merge, and a `land` that is killed outright, which cannot turn anything off; the next `land` takes the watch over or, where it refuses, turns auto-merge off.

**A part cannot be reverted alone** by `git revert` on `main`, the other price of one commit. It is taken out through its merge on the rollup's branch, applied in reverse.

**Long descriptions.** They are about 5000 to 14000 characters now, and GitHub takes 65536 for one description, so eight parts can be too long together. The longest are then cut to one common length, each with a line that says so, and the lines a check reads are kept. Leaving a part out for its length was the other way, and would have cost a run.

**Tried at GitHub** on three throwaway pull requests of one document each (#2905 to #2907) and two rollups of them (#2908, #2909), all closed with their branches deleted: without an approval both parts are left out and nothing is written; the push, the opening with the label, the part left out for a conflict and named with the one it conflicts with, the check of what was made, and a rollup made anew, which closed the old one and deleted its branch. No reviewer approved those, so for the trial alone the reading of the approval was replaced; auto-merge stayed off and no tests were asked for. `finish` was run as a dry run on #2904: all three parts are proven, and their branches wait for the release of their briefs.

**Not tried:** a rollup made by the tool from its opening to `main`. `land` ran only against a made-up GitHub, its one read of the parts excepted, which was made on #2888 and #2904. The first use shows that `land` turns auto-merge on and ends with the merge, and that `finish` closes and retires the parts.

**Open to the player's overturn:**

- One commit in `main` for a whole rollup, or the setting "Allow rebase merging" for one each.
- A rollup from two ready pull requests on, with nothing ready waiting longer than the run under way.
- The tests are asked for when the rollup is opened, beside the reviewer's check and not after it: a check that says no has then cost a run, and one that says yes has cost no time.
- The check is a comparison and a look at the files that several parts change; the parts are not reviewed again.
