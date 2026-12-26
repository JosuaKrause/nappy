# leafy-squirrel — A rollup knows what a landed one squashed · 2026-12-26 · not from an entry

**What happened.** A rollup reaches `main` as one squashed commit. Every branch built on its parts then had a common base with `main` from before the rollup, and conflicted with it in every file the rollup added. The second rollup of the move to Rust (#2941) was made by hand for that.

**Built.** `tools/rollup.py` reads `main`'s history as if what it squashed had been merged: for its own git processes alone, the squashed commit of each rollup, and of each single pull request that shares commits with a branch at hand, counts its head as a second parent (`git replace --graft` under a private `GIT_REPLACE_REF_BASE`, removed after). `make`, `check` and the new `bring-main` merge under that, and the checks of each part take the same base. `make --with <commit>` puts a commit of the rollup's own on top, and `finish` closes a named pull request that a part holds.

**The base, and why it is not the rollup's head.** The work was asked for as: where a part has a landed rollup's head, or the heads of all its parts, take that head as the common base (`git merge-tree --merge-base=`). Tried on the open branches of the move to Rust:

| Way | What decided |
|---|---|
| the rollup's head as the base, where a branch holds it | right there |
| the same, where a branch holds only some parts | merges without a conflict and alters files the branch never touched (up to 75 on the branches tried): what the branch lacks of the rollup counts as taken out by it |
| the same, only where a branch holds every part | most of those branches hold one part of the four, so they stayed left out |
| **the rollup's head as a second parent of its squash, and git picks the base** | what the branch holds of the rollup is the base, whether all, several or one part; where it holds the head, the base is that head. No file was altered that the branch had not changed, and the conflicts left were in two files that both sides had edited |

**Every rollup in `main`, also one a branch holds already.** Reading only those the branch has not taken yet was the first version, and its review showed it lose a change. A lands in a rollup and makes a line `one`; X, built on A, puts it back to `zero`; two branches stand on X and both take `main`; one of them sets `one` again. Joined, their common bases are the squash and X, and git merges those two knowing nothing of A in the squash, so the line became `zero` with no conflict. With an edit in place of the undo it was a false conflict instead, as between #2950 and #2951. With every rollup read as merged, 16 pairs of twelve open branches of the move to Rust still conflict, and in every file named there both branches have commits of their own.

**A single pull request that landed alone** is the same case with one part. Asked of each that landed since the oldest place where a branch at hand leaves `main`: does its history share a commit with the branch that `main` has not? Its last head alone was not enough, since a branch can go on after another was built on it. The heads are fetched for that: five commits of `main` for twelve open branches of the move to Rust, some 350 for the oldest open branch.

**What proves that a commit is such a squash** is git: its tree is the merge of its parent and that head. It is not the table in its message, since a rollup made by hand may name a head it does not hold; that is said and the rollup is read as merged all the same, because its commit still is the merge of its own head.

**The last merge is GitHub's, from the plain history.** A rollup made before something it is built on landed is merged there with the old base, and an undone line is lost with no conflict. The tool makes both merges into `main` as it is now and refuses where they differ.

**A last guard that knows nothing of bases.** A file that only commits in one side's history changed has to be that side's in the result. It is asked for `main` and every part, after `make`'s merges, in `check`, of GitHub's merge in `land`, and before `bring-main` merges. It reads each commit's own list of files, where a merge counts only for a file that is neither side's; reading what a merge changed against git's own merge was not taken, since that depends on the base again. A renamed file counts under both names. A file that several sides changed cannot be judged so and is listed for the reviewer.

**`bring-main` commits nothing**: a clean merge waits for the semantic review like any other (**merging-main**), and git keeps the message with the base for the commit.

**A part's own checks take the same base**, or the check of a pull request's files counts the landed rollup's files as the part's.

**A rollup's own commit is applied by its change**, after the parts, from any commit on the machine, so one made on an earlier rollup's head is carried into the rollup made anew. The description names the commit as it stands in the branch, and `check` accepts no other commit that is no merge.

**`game/target`** is in `tools/lib_regenerable_ignored.sh`, which both removal tools read, and has test cases.
