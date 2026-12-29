# Rollups: several ready pull requests, one run of the tests

What stands behind **committing**'s "Merging". Read it before making a rollup and when one's run is red.
`uv run python tools/rollup.py --help` has the commands.

**A rollup is a pull request whose branch is `main`, one merge for each approved head, and any commits of
its own**, made as objects and pushed by hash, so no worktree is touched. The tool resolves nothing.

## When

- **Two or more are ready at the same time**: approved at their heads, whoever built them. One alone lands
  with `tools/land-prs.sh`.
- **Nothing ready is held back longer than the run under way.** What is approved while a rollup's tests run
  goes into the next one, made as soon as that run has ended; nobody waits for one more to become ready.
- **Only the session that may merge makes and lands one** ("Merging"). A pull request that must be revertible
  alone stays out of one ("What `main` keeps").

## What goes in

Open, no draft, into `main`, auto-merge off, approved by a reviewer or the player at the head it has, green
on CI's own checks of a pull request's files and description taken alone, and merged without a
conflict with `main` and the parts before it. The tool names each one it leaves out and why. A conflict is
resolved on that pull request's branch (**merging-main**), and it goes into the next rollup once approved
again. The order on the command line is the order they go in, so the one that matters most stands first.

**A part's pull request goes into `main`, never into the rollup's branch.** The ruleset that asks for the
approval and dismisses it on a push guards `main` alone, and a part that goes into `main` can land by itself,
go into any rollup and be left out of one, with nothing taken back.

**A part that holds another part's approved head goes in alone where it deletes a file that the other one adds**:
the tool refuses the two together. A comment on it names the other, which is closed by hand once it is in `main`.

**A rollup's description takes no line added by hand**: it is what its parts give, and `check` fails any other. What has to
be said beside it goes into a comment.

**A branch built on a landed rollup, on one of its parts or on a pull request that landed alone goes in like
any other**: the tool takes the common base from what the branch really holds (`--help`, "read as if").
`bring-main <branch>` merges `main` into such a branch the same way (**merging-main**).

**The tool stops where a change would be lost**: a file that only one part changed, or only `main`, and that
is not as there in the result. That is no conflict to resolve but a fault of the merge, so nothing is made
until it is understood. A file two sides changed is listed by `check`, `main` counted as a side.

**A fix that belongs to no part** (two right alone and wrong together, a folder a CI job needs) is
committed in a checkout of the rollup's head (`tools/agent-setup.sh --detach`) and put in with
`make --with <commit>`, with `--instead-of` when the rollup is open already. No part's review covers it:
the description names it, and the reviewer of the rollup reads it.

## The approval and the tests

The tests are asked for when the rollup is opened, so that they run while the reviewer checks it
(**pr-review**, "A rollup is checked, not reviewed again"). **When the check says no**, the reviewer asks for
changes and nothing merges. Where only the description differs, because a part's was edited or a part was
approved again, `check --text <file>` writes the one its parts give now, and `gh pr edit <rollup> --body-file
<file>`, wrapped, puts it on without a new run. Anything else, a new commit on a part among it, needs the
rollup made anew with `--instead-of`; the run that was asked for is lost.

**A part can be taken back until the merge**: the player closes it, a reviewer asks for changes, somebody
pushes to it. So **a rollup never has auto-merge**, and `tools/land-prs.sh` is never run on one: `land`
merges it itself. It checks the rollup once more, asks for the tests if the head has none, looks at the
rollup and its parts while they run, and once `test` is green merges at once, squashed and tied to the
approved head. Otherwise it stops and says why. It leaves nothing on at GitHub, so after a `land` that was
ended it is simply run again. **One gap is left**, the second or so between the last look and the merge: a
part taken back in it still goes in, and `finish` names one that was closed then.

**What a rollup is built on must not land after it was made.** GitHub makes the last merge itself, from the
plain history, and would then drop an undone line with no conflict. `check` and `land` compare GitHub's merge
into `main` as it is now with the right one, `land` again each time `main` moves, and refuse where they
differ: the rollup is made anew with `--instead-of`. So of two open rollups with parts built on each other,
the second is made once the first has landed. `finish` compares the commit `main` got, and a `WRONG` there
is mended on `main` at once.

## A red run

1. **The machine's failure**: `tools/request-ci.sh --again <rollup>`, wrapped, then `land` again.
2. **A real one is looked for on one's own machine, with the failed check alone**, never with a run at
   GitHub for each part. The rollup's own history is one merge for each part, so git halves them, in a
   checkout of the rollup's head (`tools/agent-setup.sh --detach <head> <name>`):

   ```sh
   git bisect start --first-parent <the rollup's head> <the commit of main it starts at>
   git bisect run sh -c 'test ! -d game/crates/<crate> || tools/game.sh test <crate> <name>'
   ```

   Where the test's name or its crate says which part it is, that part's merge and the one before it are
   tried first. A test that fails on the commit of `main` too is `main`'s fault and no part's.
3. **The part is taken out by making the rollup anew**: `tools/rollup.py make --instead-of <rollup> <the
   others>` closes the old one. That is one more check and one more run for all the others together. The part
   stays open; what was found goes on it, and it is fixed on its branch. Two parts that are wrong only
   together are found as the later of the two, and fixed on its branch or by a commit of the rollup's own.

## What `main` keeps

**One commit for the whole rollup**, since the repository allows squash merges alone (`rulesets.md`). Its
message is the rollup's description: a table with each part's number, title, approved head and review, then
each part's own title and description. So a search of `git log` for a number or a word finds it, and the
release notes give each part of the game its own line. GitHub takes 65536 characters; where the descriptions are longer
together, the longest are cut and say so, and the whole text stays on the part's pull request.

**A fault found in `main` later** is traced past that one commit through the rollup's branch, which GitHub
keeps: `git fetch origin refs/pull/<rollup>/head`, then the bisection above. `git blame` names the rollup alone.

**A part is not reverted alone by `git revert`**, which takes the whole rollup back. It is taken out through its
merge on that branch, on a new branch from `main` and in a pull request of its own:
`git diff <merge>^1 <merge> | git apply -R --3way --index`. What later parts or commits built on it conflicts there
and is resolved by hand.

## After the merge

`finish` proves for each part that the approved head is the one it has now and is in the history of the head
that merged. Then it closes the part with a line that says where it went, closes the inbox notes the parts
file (`Filed from #N`), and retires the branches with `tools/prune-merged.sh --in-rollup`, which refuses what
it always refuses: a brief nobody released, unpushed or dirty work. **An open pull request that a part
holds** (its head is in that part's history) is closed and retired the same way where a description names it
by number, so a part that carries others says which. A part that fails the proof stays open and is named.
**A `finish` that failed is run again** once its reason is gone; it hands over every branch once more.
GitHub shows a part as closed, not as merged, so `tools/inbox.py reopen` is never run for one.
