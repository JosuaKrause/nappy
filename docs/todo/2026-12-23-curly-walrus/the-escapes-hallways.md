# The escape's hallways

**Part of step 11 of the order, the whole escape** ([the-whole-escape.md](the-whole-escape.md) has what all its parts share).

**What the player gets:** the hallways are real rooms: walls, the windows and their flash, floor, wall lamps, dead elevator, apartment doors and doorways, the fallen ceiling. What the room does in play (where the doors, stairs, windows and lamps are, the ways through) stays.

**Modelled** (pull request #2778, whose description has the picks open to the player's overturn). **It goes into the game after** the two hallways of the entry azure-bison (pull request #2586), which wait for the pace she walks at (pull request #2615, the entry coral-rabbit).

## What the player said of it

The doors are always under her, and all lights are out: [the-whole-escape.md](the-whole-escape.md) has both of their sentences, and they hold for this room.

- 2026-09-10: "layout of each floor. notches at the bottom left are locked apartment doors and the open two ones on the right are the staircase doors that are open and can be used to transition to the staircase map" (PLAYTEST-55), with a sketch of theirs; then of the two staircase doors "have their doors at the opposing ends. that way having a fire on the stairs forces you to enter a floor hallway and walk to the other end." (PLAYTEST-55), and where the dead elevator goes was theirs to ask: "on the other hand where would we put the elevator then?" (PLAYTEST-55), settled as the hallway's wall. Met on main, and stays: a door to the stairs at each end, the locked apartments between.
- 2026-09-12: "the downwards leading doors in the hallways are fronwards facing doors now. the placement is good but they should be small indents in the wall -- nothing more -- where closed doors should be the indent + a brown bar closing the indent (this is indicating the closed door)." (PLAYTEST-60). Replaced as to the look by "model them properly" (below); where the doors are stays, and one still has to tell a locked one from an open one at a glance.
- 2026-09-19: "the top floor right side should be completely blocked off with rubble" (PLAYTEST-94), and of its drawing "I like that rubble" (PLAYTEST-96). Met on main; the model's fallen ceiling has to read as clearly as the one they liked.
- 2026-09-10: "we need a hallway with windows that can flash (from the implied bombs)" (the record svg-completion-and-selective-rejection-retention), which is what the flash is for; and 2026-09-19: "the flashing lights in the window are too rare" · "all windows always need to flash together. a single window cannot flash by itself" · "do a biased random distribution between 100ms and 5s between flashes where the mean is 1.3s and the rest of the curve is smooth" (PLAYTEST-96). Met on main; the modelled windows flash all at once and as often.
- 2026-09-20: "it can be gloomy in the hallways and basement and maybe emergency (red?) lighting in the stairs?" (PLAYTEST-119 17). Met on main; the model is shown with the power out.
- 2026-09-25: "during the escape only the back of the door is shown anyway" (PLAYTEST-131 2), so no door here says whose it is. Met on main, and stays.
- 2026-12-03: "there are too few windows in the escape" · "it should be (window walllamp) * 3 window elevator window (walllamp window) * 3" (inbox #1971 in merry-swan). Met on main; the model keeps this row.
- 2026-12-22: "two hallways forced left side first which has a fire. second you enter in the middle and the man chases from the top floor" (inbox #2568 in frosty-elk), "Escape with two hallways -- looks fine" (inbox #2580 in plush-magpie). Open, the entry azure-bison (pull request #2586). It replaces "okay let's keep the number of floors" (PLAYTEST-136 4).
- 2026-12-23: "the hallway, stairs, lobby, and basement use models" · "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). Met in the model (pull request #2778), open in the escape: a real room, and the earlier words on single pixels no longer bind how it looks.
- 2026-12-24, of the model, dark and in the flash of an explosion: "the spacing of the apartments is odd" · "Also the lamps look very simple" (inbox #2800 in brisk-alpaca). **Open.** What it asks of the model, the filer's reading: doors at even distances, in step with the windows, inside the row of windows and lamps they gave (inbox #1971 in merry-swan, above); sconces and a hanging lamp that suit an old brownstone.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](README.md): every model.
