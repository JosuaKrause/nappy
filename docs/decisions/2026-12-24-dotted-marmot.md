# dotted-marmot — Every model has a work item of its own, which carries the player's words and is read before work goes on · 2026-12-24 · not from an entry

The player's words of 2026-12-15 on the car crash ("weirdly thin arms", inbox #2350 in woolly-elk) stood in the playtest and in one builder's brief, and not in the queue's item on the crash. The crash was modelled again nine days later without them and shown to the player, who said (all inbox #2788 in olive-lemur):

- "No my earlier feedback was that the arms were too thin. You didn't record that at all?"
- "What's the point of recording feedback if it is not looked at? It needs to be written to a place where it will actually be read"
- "Well you should have work items for each model and each item should carry its feedback and actually get read before continuing with on an item"

The last answered the assistant's proposal of one page in the repository for each thing in the game. The page was not taken: the item in the queue is the place.

**Built.**
- The lock: a brief names its items on a line `Items:`, and `.claude/hooks/project-rules.sh` refuses every edit in that branch's worktree until the transcript of the agent making it shows each read whole as it stands now, and again when an item has changed since or the agent's context was compacted (`.claude/hooks/lib_work_items.sh`). A line that names nothing it can find, and an item that is no file, are refused too, with the files that hold its words where git or the names in the queue tell; the agent corrects the line. A model's source edited under a brief with no such line is refused at every attempt.
- The check: `tools/ci_model_items.py`, in CI's gates job, fails a pull request that deletes an item with the section `## What the player said of it` unless every sentence quoted there stands within quotation marks and with its citation in a bullet or table row of a record it adds or changes, which says something beside it, or in such a section of an item it adds or changes; a `Dropped:` line of the description accounts for an item as in a queue update. An item without the section owes it nothing.
- The rules, in playtest-feedback, inbox, orchestrating, pr-review, committing, board, illustrated-png, events and CLAUDE.md.

**An earlier rule narrowed, not lifted.** "don't keep stacking more work on existing items -- you have enough tools to control exactly the work order" (inbox #1387 in mossy-bunny) stands beside "each item should carry its feedback" (inbox #2788 in olive-lemur). Read as: the first is about more work put into another entry, the second about words on the work the item already is. So feedback on a model with an open item goes into that item, and everything else stays an entry of its own.

**A reading replaced.** illustrated-png had a model stand beside today's picture on the gathering pull request and reach the game after the player's yes, both the filer's reading of inbox #2209 in woolly-raven. The player's later words are "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten) and "why do you keep adding small things?" (inbox #2752 in calm-gecko), read as: a new picture never stands beside an old version; and "So for now put everything in without waiting for my feedback" (inbox #2785 in velvet-sparrow).

**Picks, open to the player's overturn.**
- What a model's source is: `art/`, `assets/atlases/`, and any Python file under `docs/evidence/` that imports Blender's `bpy`. The last was added because the models are built there: the pictures under `art/` are written by the render, which no hook sees, so the first two alone would have said nothing to the builder of the crash.
- Neither an unread item nor a missing `Items:` line has a cap of attempts, unlike a skill: a skill can reach an agent in a way its transcript does not show, a file can always be read, and nothing an agent reads puts a line into a brief. A transcript that cannot be read lets the edit through with a line that says so. `Items: none, <reason>` is the way out for a brief that works on no model.
- What a read is: the lines a Read returned, compared with the file as it stands, or the output of a plain `cat` that holds the whole file; by the times of the two where the transcript lacks the result. The hash of what was read is kept, so the transcript is searched only while something is unread. The agent's own edit is worked out before it is made and counts as read.
- The line may name a local file by its absolute path, for words not yet in an item. It is read in whatever form it was written, and every one in a brief counts: `none` holds only where no line names an item, since an amendment that brings a model is added below a line that said there was none.
- What was read before a compaction is asked for again, though the skills are not: the summary keeps an item in a few words at most, and going on after it is the case the player named.
- The agent corrects a path that is no file, though a brief is otherwise the orchestrator's: a split on main would stop every builder of the parts until somebody wrote their lines.
- What stands beside a sentence in the record is any words besides quotations, citations and dates, and one remark may answer the several sentences of its bullet, as the items are written. The check judges none of it.
- A sentence is matched with its citation, so that a short one ("yes") is found by no accident.

**What neither sees.** A record that takes an item's bullet over with the state the item gave it and nothing new passes: the reviewer reads whether that is an answer. An item that gained a sentence on main is asked for again only once the builder's worktree has it, by a merge of main. An agent's change of an item through the shell is taken for somebody else's and asked for. Whether an answer is true, and whether the section holds all the player said, is the reviewer's to find.

**Set aside.**
- The skills' own rule for the items (let through at the third attempt, any shell command that names the file a read, never asked again), which was the first version: the player asked that the item "actually get read".
- An item that does not exist letting the edit through, which was the second version: a split, a renaming and a typing error did the same as a finished item, and the agent went on without the words.
- A line in the record for every item deleted without the section, a tool's or a doc's too: beyond what the player asked, and false for the many whose words stand in their entry's README.
- An answer behind each sentence of its own, with what the item itself wrote not counting: the items hold several sentences of one source in a bullet with one remark, and a section taken over whole failed.
- A failure for a sentence taken out of an item that stays: a misquote has to be correctable, and the reviewer sees the line go.
- A check of the section's form when an item is filed: the audit that writes the first of them was running, and the deletion check reads lists, tables, paragraphs and block quotes.
