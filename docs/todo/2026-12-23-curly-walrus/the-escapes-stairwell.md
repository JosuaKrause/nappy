# The escape's stairwell

**Part of step 11 of the order, the whole escape** ([the-whole-escape.md](the-whole-escape.md) has what all its parts share).

**What the player gets:** the stairwell is a real one: stairs, landings, doors, the shaft's wall. Its fire is [the-escapes-fire.md](the-escapes-fire.md). What the room does in play (where the doors, stairs, windows and lamps are, the ways through) stays.

**Modelled and approved** (pull request #2778 at commit 3cfa72bf2). The building it goes into has two hallways above the lobby (the record azure-bison).

## What the player said of it

The doors are always under her, and all lights are out: [the-whole-escape.md](the-whole-escape.md) has both of their sentences, and they hold for this room.

**The room:**
- 2026-09-09: "elevator is non-functioning so we need to take the staircase down a few floors (not excessively many)." (the record M102, the finale's brief). Met on main; two hallways above the lobby (the record azure-bison).
- 2026-09-10: "we need a staircase, a mechanical looking floor for the staircase shaft." (the record svg-completion-and-selective-rejection-retention). Met on main by a floor of metal plate. **Open in the model**, whose stairs have the hallway's runner on them (pull request #2778): it says what the shaft is made of and names no pixel, so "model them properly" does not replace it.
- 2026-09-10: "one note on the stairs. they should zig zag sideways not back to front." · "the two staircases in the building are just one on the left side and one on the right side" (PLAYTEST-53). Met on main, and stays.
- 2026-09-10: "the inner stairs need to work as tiles and need to be walkable so they need to be actually 2.5D and be separated in handrail and stair tiles and landings" (PLAYTEST-54). Met on main; the model needs the rail apart from the steps too, since she walks between them.
- 2026-09-10: "staircase map one staircase one each side. each floor has two doors that can be entered which lead to the same hallway layout as above. bottom doors lead to lobby" (PLAYTEST-55), of their sketch. Replaced in one point by "I'm thinking we could have one stairway map only show one stairway (instead of both in the same map) and have their doors at the opposing ends." (PLAYTEST-55): two rooms with one staircase each. Met on main, and stays, the doors to the lobby at the bottom among it.
- 2026-09-12: "the stairways are also somewhat improved but the staircase floor graphic should be vertical lines for steps" (PLAYTEST-60). Replaced as to the look by "model them properly" (below).
- 2026-09-19: "the layout of the staircase is completely wrong" (PLAYTEST-81), with their map of it, then "the stairs look good." (PLAYTEST-83), "the stairwell graphics are solved." (PLAYTEST-84). Met on main: the layout and how she walks it stay.
- 2026-09-20: "maybe emergency (red?) lighting in the stairs?" (PLAYTEST-119 17). Met on main and in the model.
- 2026-10-18: "walking on the stairs should snap to 45 up or down angles -- if the movement is towards the left it should automatically snap to the angle that is 45 towards the left (up or down depending on which stair)" (inbox #783 in minty-lemur). Met on main; the modelled flights fall 53 degrees by their picture, a pick, while she walks as before.
- 2026-12-23: "the hallway, stairs, lobby, and basement use models" · "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). Met in the model (pull request #2778), open in the escape: a real room, and the earlier words on single pixels no longer bind how it looks.

**The masked man in it:**
- 2026-09-09: "some masked pursuers that run up the stairs that can be avoided by going into a corridor and letting them pass." (the record M102, the finale's brief). **Not kept** since the two hallways (the record azure-bison): the door takes her back into the corridor only if she turns as the stairs appear, and he never passes, since a fresh one comes each time she steps out; whether that is right is asked in the review item azure-bison. The modelled doors to the corridors have to be found at a run. That he runs up is replaced by "the man chases from the top floor" (below).
- 2026-09-19: "the masked man is floating in the stairwell" (PLAYTEST-84). Met on main; look at his feet on the modelled steps.
- 2026-10-18: "the guard in the escape stairwell should start charging when the player is at the end of the second stair" · "make the radius bigger to achieve the result -- don't place him higher up" (inbox #782 in minty-lemur), "player should have to run to the door" (inbox #764 in minty-lemur), and 2026-10-24 "it is the exception to the regular warning anyway" (inbox #803 in curly-moose). Met on main. From where he runs is replaced by "the man chases from the top floor" (inbox #2568 in frosty-elk), met: he comes down from the top floor as she steps through the door to the middle of his stairs (the record azure-bison).
- 2026-12-24, of the hallways and stairwell as models: "the wall side handrails end before the stairs?" (inbox #2800 in brisk-alpaca). Met in the model (commit c4ae7afc7, pull request #2778): the rail on the wall runs on past the steps to the door's frame, which they approve below. **Open** until the room is in the game. What they asked in the same words to see with the fire is in [the-escapes-fire.md](the-escapes-fire.md).
- 2026-12-25: "Handrails, old and new -- this is good" (inbox #2813 in spotted-otter), of the rail that runs on to the door, beside the one that ended at the last step. An approval; **open** until it is in the game.
- 2026-12-25: "Out of the stairwell (clip) -- looks good" (inbox #2813 in spotted-otter), of the clip of her leaving the stairs that the fire shuts, on the model. An approval; **open** until it is in the game.
- 2026-12-25, of the clip of her coming out of the burning stairs into the hallway whose end the fire lights (commit c6c6f1548): "Out of the stairwell (clip -- looks good" (inbox #2829 in bouncy-bunny). An approval; **open** until it is in the game.
- 2026-12-25, of the handrails old and new (commit c6c6f1548): "Handrails, old and new -- new looks good" (inbox #2829 in bouncy-bunny). An approval of the rail that runs on to the door's frame; **open** until it is in the game.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](README.md): every model.
