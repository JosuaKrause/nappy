# The old evidence that can be made again is deleted from main

**What the player gets:** a checkout that is far smaller. New evidence is held to the format and size rules of **session-captures** (record brisk-gecko).

**The player's words:** "so I would be for deleting old evidence especially if it can easily be regenerated if needed (by going to the commit at the time and doing it or even from main)." · "for now it's okay if the history isn't rewritten since subagents only check out shallow anyway." (inbox #2834 in bouncy-bunny).

The history is not rewritten.

**Proposed, not asked for** (the orchestrating session's picks, open to the player's overturn): which old evidence stays, which goes and how it is left findable.

**What stays, whole:** what cannot be made again (the player's recordings, photographs, phone and frame records, run logs of their plays); model scripts, `.blend` files and inputs that a tool or a family of `tools/render_models.py` reads; and whatever `src/`, `tests/`, `tools/`, CI, a current doc, an open item or an open review item names, whether or not it could be made again. `docs/reference/` and `docs/style-references/` are not evidence. **What that leaves in the checkout:** by what was measured when they asked (the playtest file), the folders that a current doc, the code or an open item names are the largest of the three shares, over two fifths of the evidence's size.

**What is deleted from `main`:** the rest of the rendered and captured pictures, clips, sheets, logs and measurements that a build or a script makes again.

**How it is left findable:**

- A table, one line for each folder: the folder, its size, what goes, what stays, how it is made again, the last commit that holds it.
- A folder's README stays, since it carries the recipe, with one line that says the date the pictures were removed, the commit that holds them in full and `git show <commit>:<path>`. A folder with no README has its line in one list, `docs/evidence/REMOVED.md`.
- A record or a doc that shows or links a deleted picture links it by that commit on GitHub. A playtest file is never rewritten: its link may point to nothing, and where a check fails on that, the check learns the list.

The work goes in batches by month if one pull request is too large to push. It reports the size and the number of files before and after, and what a full checkout then costs. The table is reviewed before it is applied.
