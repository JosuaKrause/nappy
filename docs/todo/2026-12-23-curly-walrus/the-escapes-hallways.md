# The escape's hallways

**Part of step 11 of the order, the whole escape** ([the-whole-escape.md](the-whole-escape.md) has what all its parts share).

**What the player gets:** the hallways are real rooms: walls, the windows and their flash, floor, wall lamps, dead elevator, apartment doors and doorways, the fallen ceiling. What the room does in play (where the doors, stairs, windows and lamps are, the ways through) stays.

**Modelled** (pull request #2778, whose description has the picks open to the player's overturn). **It goes into the game after** the two hallways of the entry azure-bison (pull request #2586), which wait for the pace she walks at (pull request #2615, the entry coral-rabbit).

## What the player said of it

- 2026-09-12: "the downwards leading doors in the hallways are fronwards facing doors now. the placement is good but they should be small indents in the wall -- nothing more -- where closed doors should be the indent + a brown bar closing the indent" (PLAYTEST-60). Replaced as to the look by "model them properly" (below); where the doors are stays.
- 2026-09-19: "the top floor right side should be completely blocked off with rubble" (PLAYTEST-94 5), and of its drawing "I like that rubble" (PLAYTEST-96 3). Met on main; the model's fallen ceiling has to read as clearly as the one they liked.
- 2026-09-19: "the flashing lights in the window are too rare" (PLAYTEST-96 1), "all windows always need to flash together. a single window cannot flash by itself" (PLAYTEST-96 4), "do a biased random distribution between 100ms and 5s between flashes where the mean is 1.3s and the rest of the curve is smooth" (PLAYTEST-96 5). Met on main; the modelled windows flash all at once and as often.
- 2026-09-20: "it can be gloomy in the hallways and basement and maybe emergency (red?) lighting in the stairs?" (PLAYTEST-119 17). Met on main; the model is shown with the power out.
- 2026-12-03: "there are too few windows in the escape" · "it should be (window walllamp) * 3 window elevator window (walllamp window) * 3" (inbox #1971 in merry-swan). Met on main; the model keeps this row.
- 2026-12-22: "two hallways forced left side first which has a fire. second you enter in the middle and the man chases from the top floor" (inbox #2568 in frosty-elk), "Escape with two hallways -- looks fine" (inbox #2580 in plush-magpie). Open, the entry azure-bison (pull request #2586).
- 2026-12-23: "the hallway, stairs, lobby, and basement use models" · "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). Met in the model (pull request #2778), open in the escape: a real room, and the earlier words on single pixels below no longer bind how it looks.

**Rules of theirs that hold for it:**

- Of every model: "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten); "but yeah don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron). It goes in once it is built, reviewed and green, with no yes waited for (inbox #2785 in velvet-sparrow), and is shown beside new models alone: "why do you keep adding small things?" (inbox #2752 in calm-gecko).
