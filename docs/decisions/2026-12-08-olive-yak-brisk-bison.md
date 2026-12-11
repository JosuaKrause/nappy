# olive-yak-brisk-bison — The schoolchildren and the cafe tables are thought of as what makes them loud, and the hut stands for a door that has one · 2026-12-11

## The player's words

- Every possible thought bubble is thought through for what it teaches, and one that teaches nothing or something wrong does not appear or is altered to make sense (inbox #2066 in velvet-kestrel, second statement; the entry olive-yak's item "Pictures and words", step 5 of the joint plan in `docs/evidence/olive-yak-thought-bubble-audit-2026-12-08/plan.md`, pictures only).

## What was built

- **`ThoughtPicture`** (`src/events/simulation/views/thought_picture.gd`), a value: the region names of a thought's picture, each with the rectangle it is laid in, on one canvas, at the sizes its maker hands it, so it reads nothing (review of the first head: it read each part's size from `EventPictures.native_size()` itself). `overlaid(names, canvas)` stacks every part on one canvas (`EventPictures.overlaid(names)` hands it the first part's size: every picture that was a list of names is this), `beside(name, size)` stands a part edge to edge after the parts so far on one ground line, `standing(name, size, foot)` stands one at a foot point as `Sprites.draw_standing` stands a sprite, and `names()` hands out a copy. `HintPictures` lays its own tree and crosswalk glyphs straight from their atlas regions. `EventPictures.thought_picture_of()`, `EventInstance.thought_picture()`, `SeenThing.picture()` and `HintWatcher.subject()` hand it on, and `HintPictures` lays its parts where it places them, at their own sizes, in place of laying every name on the first one's canvas.
- **The schoolchildren's cloud holds three children side by side** (`SCHOOLCHILDREN_IN_A_THOUGHT`, 3), the pack's two children alternating (A, B, A, the side view of B), laid as `HintPictures._closure()` lays its panels. One child, the screen-edge badge's picture, reads as a passer-by, which the rule forbids; three read as the pack that shouts.
- **The cafe tables' cloud holds a table with its sitter**, seated as the street seats the sitter of a frontage's first table: the side view, its feet 0.26 of the table's width from the table's middle and 7 px up (`EventPictures.CAFE_SEAT_ALONG`, `CAFE_SEAT_LIFT`, which `RankLook._cafe_seat` now reads too, so the cloud and the street cannot drift apart). The noise is the conversation and the obstacle the table; a bare table is furniture.
- **The hut thought shows the hut where the door has one**: while a checkpoint hut is in sight, met or not, the guard at an alley's post is never the picture, and an unmet hut in sight is shown before a post listed first (`WalkThroughHutWatcher._door_to_show()`). The guard alone is the picture only at an alley's post with no hut in sight. **A post seen while a hut is in sight counts as met** (review of the first head): held back and never met, it would put its thought up the tick the hut left her view, about a door she had just walked through, a lesson she cannot act on. **A door that has held her (`EventInstance.has_chatted()`) asks nothing**, a post or a hut, since she has walked through it. The words are leafy-goose's and unchanged.
- **The sheet** (`tests/probes/olive_yak_thought_sheet.gd`) lays every cloud and a section of the altered pictures beside their alternatives; it writes to `build/olive-yak-thought-sheet/`, which git ignores, so a run never overwrites a sheet kept as evidence. The kept sheet and four in-game stills are `docs/evidence/olive-yak-pictures-2026-12-11/`.

## Measurement

- The sheet: 72 clouds laid, 38 rows that declare none, 0 problems.
- In play (scene recipes in the evidence folder, seed 11): the schoolchildren on day 3 raise "Those kids are shouting. I'd better keep away." with three children in the cloud; the cafe tables on day 3 raise "Those diners are chattering. I'll cross the street." with the table and its sitter; the hut at a district door on day 13 raises "I can walk through the guard hut." with the hut. In a played day (seed 5165, day 11, `--spawn door:22`, zoomed out to 0.6) with the hut and an alley door's two posts all in her view, the cloud holds the hut, and over 9 s the walk-through-hut thought goes up once and not again.
- Scale in the cloud (a picture with the noise sign is fitted in 28×20): three children 42×30 fit at 0.67, the same as one child (14×30, height-bound); the table with its sitter spans 26×37 and fits at 0.54, where the bare table (24×26) fitted at 0.77, so the cafe cloud draws smaller than before.
- Tests: each picture reverted fails its test (the schoolchildren branch removed, 1 failure; the cafe branch removed, 1 failure; the hut preference reverted to the first unmet door, 3 failures; a post held back by a hut no longer counted as met, 2 failures; a door that has held her no longer skipped, 2 failures).

## Read as, the builder's picks, open to the player's overturn

The item names the three pictures and asks the sheet to show each alternative beside the pick so the player chooses; the picks are built and the alternatives are on the sheet (review item olive-yak-spotted-beaver).
- **Three children, not two.** Two is the plainer alternative and draws at the same scale; three is the item's word.
- **A table with its sitter, not the bare table.** The bare table is the alternative and draws larger.
- **Edge to edge**, the children touching as `_closure()`'s panels do, not overlapping as a pack walks.
- **No post thought while any hut is in sight, met or not.** The alternative, a post shown once every hut in sight is met, would put the guard alone in a cloud beside a hut she has already been told about, the wrong-lesson shape the rule names.

## Rejected

- **A thought picture as a list of names laid on the first name's canvas**, extended with offsets per row in `HintPictures`: the placement belongs to the thing seen, as the silhouette does, and `HintPictures` would have grown a branch per look.
- **Overwriting leafy-goose's kept sheet** (`docs/evidence/leafy-goose-her-words-sheet-2026-12-10/`) with the probe's new output: a kept sheet is evidence of its own pull request; the probe now writes to scratch.
