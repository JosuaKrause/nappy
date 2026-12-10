# leafy-goose — Her words name what she sees · 2026-12-10

## The player's words

- Text only voices her thoughts and the words need improvement (inbox #2073 in striped-hare); first person singular, to herself, naming what is heard, never "loud in bursts" (inbox #2079 and #2080 in dappled-otter); noise is the reason to cross (inbox #2041 in dappled-hawk).

## What was built

Each catalogue row that raises a thought declares what she calls the thing (`ThoughtSpec.called(key)`; `EventDef.validate()` refuses a raising row with none). `Texts.THING_NAMES` holds her name for each key and `Texts.THING_SOUNDS` the sound of a loud one; `Texts` holds the seven case templates and the fixed hint lines, all first person. The key travels with the thought on `EventBus.thought_put_up` (a fifth argument, `called`) to `HintWords.line_for`, which builds the line from case and name. A lost day's reasons are first person too; a crying reason keeps its first sentence so the clock can be inserted.

## Picks, open to overturn

- One key per row, names and sounds in `Texts`, not one key per sentence.
- The between case says "I'd better hurry past." with no timing; its old lesson, a pass between beats, is gone.
- "Hmm," stands only on the chalk mark.
- A line is one HUD line, so names and sounds are short.

## Rejected

A sentence per row and case (about 150 lines with no shared voice); "Hmm," on every line (azure-toad's rule 2).
