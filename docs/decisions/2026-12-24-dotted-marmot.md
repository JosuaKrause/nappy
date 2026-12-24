# dotted-marmot — Every model has a work item of its own, which carries the player's words and is read before work goes on · 2026-12-24 · not from an entry

The player's words of 2026-12-15 on the car crash ("weirdly thin arms", inbox #2350 in woolly-elk) stood in the playtest and in one builder's brief, and not in the queue's item on the crash. The crash was modelled again nine days later without them and shown to the player, who said (all inbox #2788):

- "No my earlier feedback was that the arms were too thin. You didn't record that at all?"
- "What's the point of recording feedback if it is not looked at? It needs to be written to a place where it will actually be read"
- "Well you should have work items for each model and each item should carry its feedback and actually get read before continuing with on an item"

The last answered the assistant's proposal of one page in the repository for each thing in the game. The page was not taken: the item in the queue is the place.

**Built.**
- The lock: a brief names its items on a line `Items:`, and `.claude/hooks/project-rules.sh` refuses the first edit in that branch's worktree until each is read whole in the transcript of the agent making the edit, by the mechanism that holds the skills (one index entry each, the same markers, two refusals at most). A model's source edited under a brief with no such line is refused at every attempt.
- The check: `tools/ci_model_items.py`, in CI's gates job, fails a pull request that deletes an item with the section `## What the player said of it` unless every sentence quoted there stands in a record it adds or changes with an answer beside it, or in the same section of an item it adds or changes.
- The rules, in playtest-feedback, inbox, orchestrating, pr-review, committing, board, illustrated-png, events and CLAUDE.md.

**An earlier rule narrowed, not lifted.** "don't keep stacking more work on existing items -- you have enough tools to control exactly the work order" (inbox #1387 in mossy-bunny) stands beside "each item should carry its feedback" (inbox #2788). Read as: the first is about more work put into another entry, the second about words on the work the item already is. So feedback on a model with an open item goes into that item, and everything else stays an entry of its own.

**A reading replaced.** illustrated-png had a model stand beside today's picture on the gathering pull request and reach the game after the player's yes, both the filer's reading of inbox #2209 in woolly-raven. The player's later words are "why do you keep adding small things?" (inbox #2752 in calm-gecko), of old versions in the pictures, and "So for now put everything in without waiting for my feedback" (inbox #2785 in velvet-sparrow).

**Picks, open to the player's overturn.**
- What a model's source is: `art/`, `assets/atlases/`, and any Python file under `docs/evidence/` that imports Blender's `bpy`. The last was added because the models are built there: the pictures under `art/` are written by the render, which no hook sees, so the first two alone would have said nothing to the builder of the crash.
- A missing `Items:` line has no cap of attempts. An unread item has one because it may have reached the agent in a way the transcript does not show; nothing an agent reads puts a line into a brief. `Items: none, <reason>` is the way out for a brief that works on no model.
- The line may name a local file by its absolute path, for words not yet in an item.
- An answer in the record is any text of its own behind the sentence. What the item itself wrote there does not count, since it was there before the work.

**What neither sees.** A shell command that names an item's path counts as a read, a partial one included, as it does for a skill. An agent that has read an item is not asked again when the item changes. A deleted item without the section is not known to be a model's. Whether an answer is true, and whether the section holds all the player said, is the reviewer's to find.

**Set aside.**
- A failure for a sentence taken out of an item that stays: a misquote has to be correctable, and the reviewer sees the line go.
- A check of the section's form when an item is filed: the audit that writes the first of them was running, and the deletion check reads lists, tables, paragraphs and block quotes.
