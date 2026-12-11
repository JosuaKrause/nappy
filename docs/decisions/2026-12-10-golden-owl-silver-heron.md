# golden-owl — Queue layout: a README names no item file that is gone, no queue file narrates work done · 2026-12-11

Entry: "One mechanism per pull request, the debate for structural designs only, and lint for the paperwork findings", item "Lint: the queue's layout". The player's words: inbox #2106 in azure-stork ("do all four"); the check is the second in the classification's list of five, which the player did not name (the entry's "Proposed, not asked for").

## What is built

`tools/check_queue_layout.py`, a host-`python3` check (3.9-compatible, pinned in `pyproject.toml`) that `tools/lint.sh` runs on a full lint and on any named `docs/todo/<entry>/*.md`, so the post-edit hook and CI's `gates` job run it. It reads every Markdown file of every queue entry and fails:

- **a README that names an item file that is gone**: a backticked bare `.md` name that is no file of the entry's folder and no file anywhere in the repository (so `SKILL.md` or `CLAUDE.md` is not read as an item), or a backticked `docs/todo/<entry>/<name>.md` into its own entry that does not exist; a name right after "new", "no", "to be written" or "not yet written" is not read;
- **a narration of work done**: a line opening with Built, Done, Merged, Shipped, Landed, Implemented or Finished followed by a colon, a dash, a full stop or a place (in, by, via, as), or a sentence saying work was merged, built, landed, shipped, implemented, fixed or finished in a PR number, a pull request, a branch or a backticked branch name, or "PR #N merged".

Let through: a sentence with a future or conditional marker (to be, once, until, before, after, when, will, would, should, must, if, unless, not yet, nothing is), a sentence that cites the player's words (`inbox #N in <name>`, `<name> #N`, `PLAYTEST-N`) or sits in double quotes, a quote block, a fenced block and a `lint-allow` line. `tools/test_check_queue_layout.py` holds the cases and is in `tools/pycheck.sh`.

## What was measured, and what was chosen

- **The listing half was dropped.** Of the 47 entries that have item files, 13 name any of them in their README and 34 do not, so the listing is the exception. The item allowed dropping the half on that measurement; the measurement and the call to drop it are the builder's, open to the player's overturn. An "item file the README leaves out" rule would pass the 34 by its own wording and be a rule about 13 entries; it is not built. The other half, a README naming a gone file, found no hit among those 13.
- **The narration shapes found no hit in the current queue**, so no entry file was edited. The queue holds sentences in other shapes that a script cannot tell from a true statement ("the fix shipped", "are built and recorded in" a record) and which the check does not flag, a false negative the item accepted by flagging a status word only in the shapes above. The two found, in the merry-lynx and round-wombat READMEs, are reworded in this pull request to say what is open.
- **The classification's "an entry with no item files left is deleted" is not a check**: an entry may be filed with a README and no item files (16 of the 63 entries have none), so an emptied entry cannot be told from one filed that way.

## Rejected

- **The branch-name prefixes** (`tooling-`, `game-`, `rules-`, `docs-`, `art-`, `fix-`, `feature-`, `agent-`) that make a backticked name a branch are the builder's pick, open to the player's overturn: a two-word record name looks the same and must not be a hit.
- **A bare "built" or "done" as a hit**: the queue says "Nothing is built before the player answers it" and "done when" in future and definitional senses.
- **A check on the files a pull request changes only**, leaving old hits: the current queue has none, so the whole queue is read.
- **Extending `tools/check_doc_paths.py`**: it reads the governed docs and skips the queue on purpose, since a queue entry may name a file not written yet; this check reads the queue alone and imports that script's backtick and fence readers instead of copying them.
