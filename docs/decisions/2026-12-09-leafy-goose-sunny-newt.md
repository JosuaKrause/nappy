# leafy-goose — Her words name what she sees · 2026-12-10

## The player's words

- Text only voices her thoughts and the words need improvement (inbox #2073 in striped-hare); first person singular, to herself, naming what is heard, never "loud in bursts" (inbox #2079 and #2080 in dappled-otter); noise is the reason to cross (inbox #2041 in dappled-hawk).

## What was built

Each catalogue row that raises a thought declares what she calls the thing (`ThoughtSpec.called(key)`; `EventDef.validate()` refuses a raising row with none). `Texts.THING_NAMES` holds her name for each key and `Texts.THING_SOUNDS` the sound of a loud one; `Texts` holds the seven case templates and the fixed hint lines, all first person. The key travels with the thought on `EventBus.thought_put_up` (a fifth argument, `called`) to `HintWords.line_for`, which builds the line from case and name. A lost day's reasons are first person too; a crying reason keeps its first sentence so the clock can be inserted.

## The timed case is gone

The first build kept *between* with the line "I'd better hurry past." The review of the pull request measured what that line asks of her: on the man shouting's own field a pass at a walk nets about +8 on the meter and a run past about +65, and "hurry" can only mean run, so the line taught the costly move. The player's words had already taken its lesson away ("bursts don't matter", inbox #2080 in dappled-otter), and gave the man shouting his own line ("that guy is yelling. I should cross the street"). So the case went: `ThoughtSpec.timed()`, `SeenCase.BETWEEN`, `Texts.THOUGHT_BETWEEN`, and the two `EventInstance` questions that only it read (`beats()`, `paces_a_beat()`). The man shouting is told by the plain cases (*cross* where his noise on the far sidewalk is no more than what walking recovers, 6 a second, the line the far-sidewalk check draws for every thing, and the far sidewalk is open with a crosswalk near; *keep away* otherwise), the loudspeaker mast and the basement steam are *keep away*. This departs from the day-1 lesson of timing the man shouting's beat (the sketch answering gentle-owl #1253, step 5) and answers it through the player's words.

**Measured** (the #2095 gates' method, the mid place and the instant reader, seeds 1 to 150 and 1000 to 1299, `docs/evidence/leafy-goose-her-words-sheet-2026-12-10/`): day 1, the man shouting was *between* on 415, 416 and 413 of 450 walks (LINE, CROSSING, HIS) and is *keep away* on the same walks; his *cross* stays 5, 4 and 8 walks, the only walks where crossing is true of him; day 2, 7 walks change the same way (seeds 56, 64, 122, 129, 1045, 1201, 1288) and the crash's *not that way* is 419 of 450 before and after; no thought's time changes on any walk. **The cross test is shared**: `SeenThings._crossing_answers()` serves every row that declares crossing (the man shouting, the dog walker, the cafe tables, the street musician, the market stall, the leaf blower, the ice cream van), and the second review made it draw the far-sidewalk check's own line (the far lane's noise at the top of the beat, no more than `Tuning.EXCITEMENT_DECAY_WALKING`) in place of "none of it". **That changes no walk**: re-run on the same seeds the three day-1 walkers and day 2 have exactly the walks of the first measurement (no row and no walk changes, and no time), because the man shouting's field at the top of its beat is at least about 10 a second on the far sidewalk's farther lane (worked out from the row, not measured: peak 20, falling as 1 - t squared over 45 to 210 px, and that lane is 128 to 160 px across the street from the lane he stands in), over the 6 the rule allows. So the man shouting's *cross* is on 5, 4 and 8 of 450 day-1 walks (LINE, CROSSING, HIS), about 1 to 2 in a hundred, and his *keep away* on the other 415, 416 and 413; on day 2, 5 of the 12 walks that meet him are *cross*: the player's own line is said of him rarely, and the rest of the time what is true by the game's own measure of a beat's top is that his noise on the far sidewalk is more than walking recovers. That the review's own measurements (a pass past him on the far sidewalk nets -11 to -21, she still calms) put him on the other side of the line is a difference of measure, a pass over the whole pulsing field against the top of the beat, and is open to the player's say (a row's pass net as the test instead of the beat's top).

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
