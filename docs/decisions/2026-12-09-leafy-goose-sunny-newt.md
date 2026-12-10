# leafy-goose — Her words name what she sees · 2026-12-10

## The player's words

- Text only voices her thoughts and the words need improvement (inbox #2073 in striped-hare); first person singular, to herself, naming what is heard, never "loud in bursts" (inbox #2079 and #2080 in dappled-otter); noise is the reason to cross (inbox #2041 in dappled-hawk).

## What was built

Each catalogue row that raises a thought declares what she calls the thing (`ThoughtSpec.called(key)`; `EventDef.validate()` refuses a raising row with none). `Texts.THING_NAMES` holds her name for each key and `Texts.THING_SOUNDS` the sound of a loud one; `Texts` holds the seven case templates and the fixed hint lines, all first person. The key travels with the thought on `EventBus.thought_put_up` (a fifth argument, `called`) to `HintWords.line_for`, which builds the line from case and name. A lost day's reasons are first person too; a crying reason keeps its first sentence so the clock can be inserted.

## The timed case is gone

The first build kept *between* with the line "I'd better hurry past." The review of the pull request measured what that line asks of her: on the man shouting's own field a pass at a walk nets about +8 on the meter and a run past about +65, and "hurry" can only mean run, so the line taught the costly move. The player's words had already taken its lesson away ("bursts don't matter", inbox #2080 in dappled-otter), and gave the man shouting his own line ("that guy is yelling. I should cross the street"). So the case went: `ThoughtSpec.timed()`, `SeenCase.BETWEEN`, `Texts.THOUGHT_BETWEEN`, and the two `EventInstance` questions that only it read (`beats()`, `paces_a_beat()`). The man shouting is told by the plain cases (*cross* where the far sidewalk is free of his noise, *keep away* otherwise), the loudspeaker mast and the basement steam are *keep away*. This departs from the day-1 lesson of timing the man shouting's beat (the sketch answering gentle-owl #1253, step 5) and answers it through the player's words.

**Measured** (the #2095 gates' method, the mid place and the instant reader, seeds 1 to 150 and 1000 to 1299, `docs/evidence/leafy-goose-her-words-sheet-2026-12-10/`): day 1, the man shouting was *between* on 415, 416 and 413 of 450 walks (LINE, CROSSING, HIS) and is *keep away* on the same walks; his *cross* stays 5, 4 and 8 walks, the only walks where crossing is true of him; day 2, 7 walks change the same way (seeds 56, 64, 122, 129, 1045, 1201, 1288) and the crash's *not that way* is 419 of 450 before and after; no thought's time changes on any walk. The player's own line, "I should cross the street", is therefore said of the man shouting on only those few walks: on the rest his noise reaches the far sidewalk too, crossing would not help, and the true thing she thinks is that she should keep away.

**It answers olive-yak's "Pictures and words" probe** of the man shouting, passed timed against untimed: the probe asked whether a timed pass teaches anything true, and the player's words settle that no lesson is timed, so the probe and the board question it would have led to are not needed; the item keeps its pictures (the schoolchildren, the cafe tables, the hut thought's picture) and loses the probe sentence, since nothing about it is still open.

## The hut and the post

The deleted item carried the hut thought's line at an alley's mouth. The thought is said of two places: a checkpoint's hut (she may walk through it) and an alley's post (a guard standing alone, no hut). `WalkThroughHutWatcher` says which it is as what she calls the door (`HUT` or `POST`, handed on with the thought like a thing's name), and `HintWords` has a line for each: "I can walk through the guard hut." and "The guard will let me through."

## Picks, open to overturn

- One key per row, names and sounds in `Texts`, not one key per sentence (the filer's proposal, with the plainer alternative of a table keyed by row id).
- "Hmm," stands only on the chalk mark.
- A line is one HUD line, so names and sounds are short.
- The fine-far line says "but not on my side", the fine-quiet line "I can get past that dumpster on this side", the musician "is playing loud", the street chase "that robber" (the review's proposals).

## Rejected

A sentence per row and case (about 150 lines with no shared voice); "Hmm," on every line (azure-toad's rule 2).
