# The old evidence that can be made again is deleted from main

**What the player gets:** a checkout without the old pictures that are proven to be easily made again. Most old evidence lacks such a proof and stays, so the checkout gets only a little smaller (`docs/evidence/brisk-gecko-what-goes-2026-12-25/table.md` has the sums). New evidence is held to the format and size rules of **session-captures** (record brisk-gecko).

**The player's words:** "so I would be for deleting old evidence especially if it can easily be regenerated if needed (by going to the commit at the time and doing it or even from main)." · "for now it's okay if the history isn't rewritten since subagents only check out shallow anyway." (inbox #2834 in bouncy-bunny).

The history is not rewritten.

**Proposed, not asked for** (the orchestrating session's picks, open to the player's overturn): which old evidence stays, which goes and how it is left findable.

**Everything stays unless its folder proves that it can go**, and only pictures and clips go. What goes by mistake is gone from `main`, and a list of reasons to stay can never be shown to be whole. A folder has to have every one of these:

- **A full recipe:** a commit that GitHub has and the command that made the picture, both written in the folder, with what the command runs in that commit. A folder that holds a script stays, since what its script reads is not known.
- **A clean checkout:** a log, a paper or a run's name gives the game's version with that commit, and nothing in the folder says `-dirty`. A folder that names no version stays.
- **Nobody was asked about it:** no playtest, inbox note, review item (open or answered), record, README or text of the page of pictures shows the picture to the player as a choice, a candidate, a question or as turned down.
- **Old and let go:** its newest file is older than seven days on the day of the deletion, and no code, tool, CI step, current document, open item, open review item, other folder's script or open pull request names it.

A person reads each folder that passes the search, and only a line of theirs in `tools/evidence-deletion-read.tsv` lets it go. How much goes is no goal.

**How it is left findable:**

- A table, one line for each capture that goes: its files, their size, the commit and the command that make it again, and what proves the rest; it names the commit of `main` it was read from, which holds every file. The folders that stay are in it with the proofs they lack.
- A folder's README stays, since it carries the recipe, with one line that says the date the pictures were removed, the commit that holds them in full and `git show <commit>:<path>`. A folder with no paper keeps its pictures.
- A record or a doc that shows or links a deleted picture links it by that commit on GitHub. A playtest file is never rewritten: its link may point to nothing, and where a check fails on that, the check learns the list.

**The table is made anew on the day of the deletion**, from `main` as it is then: `uv run python tools/evidence_deletion.py --out <table>`, which looks for the proofs above and deletes nothing. The one under `docs/evidence/brisk-gecko-what-goes-2026-12-25/` shows what the rules come to and is not deleted from. The new one is compared with it, and a reviewer reads every row that is new before its files go. `--unread <file>` prints what is to be read of a folder that lacks only the reading, and `--list <file>` the paths that go. A line of the reading lapses when its folder or what a record says of it changes, and the folder stays until it is read again.

**Two sentences become false with the deletion** and are changed in the same pull request: the first of `docs/evidence/README.md`, that every log or screenshot a doc refers to lives in that tree, and the rule of the skill playtest-feedback it points to. The records and READMEs that name a folder that loses files are listed near the table's end; a footprint line in such a folder's README changes with it.

**What needs Godot comes only from history once the game has moved to Rust** (inbox #2897, on GitHub): all that goes is drawn by the game, so "or even from `main`" is over for it then. It is made again at the old commit with Godot 4.7.2, which has to stay obtainable, and many of those commits are not on `main` but only under `refs/pull/N/head`.

It reports the size and the number of files before and after, and what a full checkout then costs. The table is reviewed before it is applied.
