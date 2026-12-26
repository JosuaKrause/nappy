# leafy-squirrel — A rollup knows what a landed one squashed · 2026-12-26 · not from an entry

**What happened.** A rollup reaches `main` as one squashed commit. Every branch built on its parts then had a common base with `main` from before the rollup, and conflicted with it in every file the rollup added. The second rollup of the move to Rust (#2941) was made by hand for that.

**Built.** `tools/rollup.py` reads `main`'s history as if each rollup in it had been merged: for its own git processes alone, each rollup's squashed commit counts the rollup's head as a second parent (`git replace --graft` under a private `GIT_REPLACE_REF_BASE`, removed after). `make`, `check` and the new `bring-main` merge under that, and the checks of each part take the same base. `make --with <commit>` puts a commit of the rollup's own on top, and `finish` closes a named pull request that a part holds.

**The base, and why it is not the rollup's head.** The work was asked for as: where a part has a landed rollup's head, or the heads of all its parts, take that head as the common base (`git merge-tree --merge-base=`). Tried on the open branches of the move to Rust:

| Way | What decided |
|---|---|
| the rollup's head as the base, where a branch holds it | right there |
| the same, where a branch holds only some parts | merges without a conflict and alters files the branch never touched (up to 75 on the branches tried): what the branch lacks of the rollup counts as taken out by it |
| the same, only where a branch holds every part | most of those branches hold one part of the four, so they stayed left out |
| **the rollup's head as a second parent of its squash, and git picks the base** | what the branch holds of the rollup is the base, whether all, several or one part; where it holds the head, the base is that head. No file was altered that the branch had not changed, and the conflicts left were in two files that both sides had edited |

Where a newer rollup was built on an older one, the newer one's history holds the older one's squashed commit, which is grafted too, so the older head is inside the newer one and the two do not stand beside each other as bases.

**`bring-main` commits nothing**: a clean merge waits for the semantic review like any other (**merging-main**), and git keeps the message with the base for the commit.

**A part's own checks take the same base**, or the check of a pull request's files counts the landed rollup's files as the part's.

**A rollup's own commit is applied by its change**, after the parts, from any commit on the machine, so one made on an earlier rollup's head is carried into the rollup made anew. The description names the commit as it stands in the branch, and `check` accepts no other commit that is no merge.

**`game/target`** is in `tools/lib_regenerable_ignored.sh`, which both removal tools read, and has test cases.
