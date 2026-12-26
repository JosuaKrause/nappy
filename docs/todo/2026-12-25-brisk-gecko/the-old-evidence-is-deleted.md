# The old evidence that can be made again is deleted from main

**What the player gets:** a checkout that is far smaller. New evidence is held to the format and size rules of **session-captures** (record brisk-gecko).

**The player's words:** "so I would be for deleting old evidence especially if it can easily be regenerated if needed (by going to the commit at the time and doing it or even from main)." · "for now it's okay if the history isn't rewritten since subagents only check out shallow anyway." (inbox #2834 in bouncy-bunny).

The history is not rewritten.

**Proposed, not asked for** (the orchestrating session's picks, open to the player's overturn): which old evidence stays, which goes and how it is left findable.

**What stays, whole:** what cannot be made again (the player's recordings, photographs, phone and frame records, run logs of their plays, copies of them too); what was put before the player or made for them to judge, and what they turned down; what a kept README, script or record needs in order to be followed; a folder whose own words leave it in doubt that it can be made again, and what was made from a checkout with changes, whether its name or its log says so; model scripts, `.blend` files and inputs that a tool or a family of `tools/render_models.py` reads; and whatever `src/`, `tests/`, `tools/`, CI, a current doc, an open item or an open review item names, whether or not it could be made again. `docs/reference/` and `docs/style-references/` are not evidence. **What that leaves in the checkout:** by what was measured when they asked (the playtest file), the folders that a current doc, the code or an open item names are the largest of the three shares, over two fifths of the evidence's size.

**What "old" means:** a file goes only if its folder's newest file is older than seven days on the day of the deletion, and no open pull request, open item or open review item names the folder.

**What is deleted from `main`:** the rest of the rendered and captured pictures, clips, sheets, logs and measurements that a build or a script makes again.

**How it is left findable:**

- A table, one line for each folder: the folder, its size, what goes, what stays, how it is made again, the last commit that holds it.
- A folder's README stays, since it carries the recipe, with one line that says the date the pictures were removed, the commit that holds them in full and `git show <commit>:<path>`. A folder with no README has its line in one list, `docs/evidence/REMOVED.md`.
- A record or a doc that shows or links a deleted picture links it by that commit on GitHub. A playtest file is never rewritten: its link may point to nothing, and where a check fails on that, the check learns the list.

**The table is made anew on the day of the deletion**, from `main` as it is then: `uv run python tools/evidence_deletion.py --out <table>`, which decides by the rules above, asks for every file at the commit it writes and deletes nothing. The one under `docs/evidence/brisk-gecko-what-goes-2026-12-25/` shows what the rules come to and is not deleted from. The new one is compared with it, and a reviewer reads every row that is new before its files go. A folder whose words nobody has read stays; `--passages <file>` prints the sentences, and a line in `tools/evidence-deletion-read.tsv` settles it.

**Two sentences become false with the deletion** and are changed in the same pull request: the first of `docs/evidence/README.md`, that every log or screenshot a doc refers to lives in that tree, and the rule of the skill playtest-feedback it points to. The links in kept READMEs to files that go, and the footprint lines, are listed at the table's end.

**What needs Godot comes only from history once the game has moved to Rust** (inbox #2897, on GitHub): most of what goes is drawn by the game, so "or even from `main`" is over for it then. It is made again at the old commit with Godot 4.7.2, which has to stay obtainable, and many of those commits are not on `main` but only under `refs/pull/N/head`. A folder that names no commit has the one on its line of the table, the commit that brought it to `main`. Times taken on one machine do not come back as the same numbers on another; for those, the files in the history are the only source.

The work goes in batches by month if one pull request is too large to push. It reports the size and the number of files before and after, and what a full checkout then costs. The table is reviewed before it is applied.
