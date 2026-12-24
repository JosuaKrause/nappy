# The escape's stairwell

**Part of step 11 of the order, the whole escape** ([the-whole-escape.md](the-whole-escape.md) has what all its parts share).

**What the player gets:** the stairwell is a real one: stairs, landings, doors, the shaft's wall. Its fire is [the-escapes-fire.md](the-escapes-fire.md). What the room does in play (where the doors, stairs, windows and lamps are, the ways through) stays.

**Modelled** (pull request #2778). **It goes into the game after** the two hallways of the entry azure-bison (pull request #2586), which wait for the pace she walks at (pull request #2615, the entry coral-rabbit).

## What the player said of it

- 2026-09-10: "one note on the stairs. they should zig zag sideways not back to front." · "the two staircases in the building are just one on the left side and one on the right side" (PLAYTEST-53). Met on main, and stays.
- 2026-09-10: "the inner stairs need to work as tiles and need to be walkable so they need to be actually 2.5D and be separated in handrail and stair tiles and landings" (PLAYTEST-54). Met on main; the model needs the rail apart from the steps too, since she walks between them.
- 2026-09-12: "the stairways are also somewhat improved but the staircase floor graphic should be vertical lines for steps" (PLAYTEST-60). Replaced as to the look by "model them properly" (below).
- 2026-09-19: "the layout of the staircase is completely wrong" (PLAYTEST-81), with their map of it, then "the stairs look good." (PLAYTEST-83). Met on main: the layout and how she walks it stay.
- 2026-09-19: "the masked man is floating in the stairwell" (PLAYTEST-84 4). Met on main; look at his feet on the modelled steps.
- 2026-09-20: "maybe emergency (red?) lighting in the stairs?" (PLAYTEST-119 17). Met on main and in the model.
- 2026-10-18: "walking on the stairs should snap to 45 up or down angles" (inbox #783 in minty-lemur). Met on main; the modelled flights fall 53 degrees by their picture, a pick, while she walks as before.
- 2026-12-23: "the hallway, stairs, lobby, and basement use models" · "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). Met in the model (pull request #2778), open in the escape: a real room, and the earlier words on single pixels below no longer bind how it looks.

**Rules of theirs that hold for it:**

- Of every model: "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten); "but yeah don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron). It goes in once it is built, reviewed and green, with no yes waited for (inbox #2785 in velvet-sparrow), and is shown beside new models alone: "why do you keep adding small things?" (inbox #2752 in calm-gecko).
