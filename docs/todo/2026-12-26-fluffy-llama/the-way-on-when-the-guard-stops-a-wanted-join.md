# The way on when the guard stops a wanted join

**What there is.** `tools/rollup.py` stops where the joined result would lose a change: a file that only one side changed and that is not as that side has it. In one case it stops a join somebody wants: a part's own merge kept its side of a file that no commit of the part ever changed, so another side's change was turned down inside that merge. Stopping is the safe answer, since nothing else records the choice. But it stops the whole rollup, the message does not name the part whose merge did it, and it also names parts that only hold `main`'s version.

The way on is a commit in that part that touches the file. Nothing says so.

**Built when:** `.claude/skills/committing/references/rollups.md` says the way on, so that nobody goes around the tool.
