# curly-walrus — The escape's hallways, stairwells and their fire are models · 2026-12-25

**What was built.** The two hallways above the lobby, the two stairwells and the fire on the left one are the approved models of
`docs/evidence/curly-walrus-escape-hallways-and-stairwell-2026-12-24/`, whose README has what each part is for, in the running game
(`docs/evidence/curly-walrus-the-escapes-rooms-in-the-game-2026-12-25/`). One picture a room takes the place of its tiles, walls, windows, lamps, elevator, doors, rubble and shaft panels
(`BuildingRooms`, `src/interior/building_rooms.gd`). The old drawings of those rooms are deleted, the first stair kit and the floors
nothing bound with them. The lobby and the basement keep theirs until their own steps.

**One thing of play moved, a pick open to the player's overturn: who comes up from the lobby is stopped below the lowest flame**
(`BuildingPlan.burning_steps()`), and stands clear of the fire, seen whole before it, as she stood before the old, smaller fire. The
modelled fire burns down over the first steps of the lower flight, where the old one stood on the landing alone, and its body of 30 px
let her walk up into the flames. Nothing needs those steps: the way out leaves this shaft by the door above the fire, that door is
reached from above and from its hallway, no task and nobody is there, the masked man runs the other stairs, and she can always turn
round and go down. From above the fire's own body stops her where it did. What the fire costs is asked of the map as before, so at each
distance it is the same; the nearest she comes from below is some 175 px, where it was 44. Tried and rejected: the flames always over
her, in which she vanished, and the flames behind her, in which she stood in the middle of the fire unharmed; a longer body for the
fire, since what it costs is measured from that.

**Nothing else of play moved:** the map's floor, doors, flights and bodies, the fire's tile and cost, the masked man's line and start, the
flash's rhythm and the red light are untouched.

**What sorts how.** The room, the fire's light on it, the smoke and the haze are under her; the hanging lamp is over everything. The
rails toward the eye and the fire stand on the floor and sort with her by their feet: a rail is over whoever walks its flight, and the
flames are before the upper flight's rail and post and behind the lower one's (inbox #2828 in bouncy-bunny). The
entities' own order does it, with nothing made for it. Doors are in the room's picture and so under her always.

**The fire gives light.** The building's red is laid over everything in it, so what shines wears that color's inverse and shows its own:
the flames' colors read off the running game are the model's to the number. She is lit the nearer she stands to it. **Tried and
rejected:** flames brighter and darker with what the fire costs at the moment, in the place of today's that grew and shrank with it;
they came out dull beside the approved clip. Scaling the one picture would lift the upper rows of flames off their steps. The rim
round the fire breathes with the cost, as the rim of anything that charges the meter.

**The fire lights the left end alone** (inbox #2827 in bouncy-bunny). In the render the glass of a wall lamp takes the fire's light
however far off it hangs, so the lamps glowed along the whole lower hallway; `install.py` dims each to what the wall beside it gets.

**Pages.** The rooms are a page of their own, `escape_rooms`, 8.8 MB, held from an escape's boot that opens in the building and
given back as she walks out. The old drawings took 0.5 MB for the building's inside, of which 0.1 MB is left. The smoke's pictures are
half its size and drawn twice as large, which changes no pixel to be seen and saves 4.1 MB.

**Picks, open to the player's overturn:**
- **The hallways are lighter than the drawing they replace**: the light over them is (0.70, 0.72, 0.86) for (0.46, 0.48, 0.62), the one
  the approved pictures were laid under; their own picture is dark already. The lobby keeps the old light until its model goes in, so
  it is darker than the hallways she comes from.
- **The rows of doors, windows and lamps are the picture's**, no longer the map's, which held them for the old drawing alone.
- **The apartments' doors stand at columns 3, 7 and 11**, three for the old four, evenly spaced as approved.

## What the player said of it

**The rooms in the running game:**

- 2026-12-26: "New: the escape's new rooms, in the running game -- cool" (inbox #2872 in plush-hedgehog), of the clips of the fire on the way down, the hallway and the chase down the right stairs. An approval of the rooms as they are in the game. The page asked beside it whether it is all right that running down is the only way out there and that going back into the hallway hardly works any more; that they did not answer by itself, and it stays as built, not asked again unless they bring it up from playing.

**The hallways:**

- 2026-09-10: "layout of each floor. notches at the bottom left are locked apartment doors and the open two ones on the right are the staircase doors that are open and can be used to transition to the staircase map" (PLAYTEST-55), with a sketch of theirs; then of the two staircase doors "have their doors at the opposing ends. that way having a fire on the stairs forces you to enter a floor hallway and walk to the other end." (PLAYTEST-55), and where the dead elevator goes was theirs to ask: "on the other hand where would we put the elevator then?" (PLAYTEST-55), settled as the hallway's wall. Met on main, and stays: a door to the stairs at each end, the locked apartments between.
- 2026-09-12: "the downwards leading doors in the hallways are fronwards facing doors now. the placement is good but they should be small indents in the wall -- nothing more -- where closed doors should be the indent + a brown bar closing the indent (this is indicating the closed door)." (PLAYTEST-60). Replaced as to the look by "model them properly" (below); where the doors are stays, and one still has to tell a locked one from an open one at a glance.
- 2026-09-19: "the top floor right side should be completely blocked off with rubble" (PLAYTEST-94), and of its drawing "I like that rubble" (PLAYTEST-96). Met on main; the model's fallen ceiling has to read as clearly as the one they liked.
- 2026-09-10: "we need a hallway with windows that can flash (from the implied bombs)" (the record svg-completion-and-selective-rejection-retention), which is what the flash is for; and 2026-09-19: "the flashing lights in the window are too rare" · "all windows always need to flash together. a single window cannot flash by itself" · "do a biased random distribution between 100ms and 5s between flashes where the mean is 1.3s and the rest of the curve is smooth" (PLAYTEST-96). Met on main; the modelled windows flash all at once and as often.
- 2026-09-20: "it can be gloomy in the hallways and basement and maybe emergency (red?) lighting in the stairs?" (PLAYTEST-119 17). Met on main; the model is shown with the power out.
- 2026-09-25: "during the escape only the back of the door is shown anyway" (PLAYTEST-131 2), so no door here says whose it is. Met on main, and stays.
- 2026-12-03: "there are too few windows in the escape" · "it should be (window walllamp) * 3 window elevator window (walllamp window) * 3" (inbox #1971 in merry-swan). Met on main; the model keeps this row.
- 2026-12-22: "two hallways forced left side first which has a fire. second you enter in the middle and the man chases from the top floor" (inbox #2568 in frosty-elk), "Escape with two hallways -- looks fine" (inbox #2580 in plush-magpie). Met: the building has two hallways above the lobby (the record azure-bison). It replaces "okay let's keep the number of floors" (PLAYTEST-136 4).
- 2026-12-23: "the hallway, stairs, lobby, and basement use models" · "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). Met: in the game (`along-the-hallway.clip.webp`), a real room, and the earlier words on single pixels no longer bind how it looks.
- 2026-12-24, of the model, dark and in the flash of an explosion: "the spacing of the apartments is odd" · "Also the lamps look very simple" (inbox #2800 in brisk-alpaca). Changed in the model and approved there (below); met: in the game (`along-the-hallway.clip.webp`). What it asks of the model, the filer's reading: doors at even distances, in step with the windows, inside the row of windows and lamps they gave (inbox #1971 in merry-swan, above); sconces and a hanging lamp that suit an old brownstone.
- 2026-12-25, of the picture of the hallway before and now (commit c6c6f1548): "I don't understand -- only one side would have the fire glow, no?" · "also when would the light be on? or is it emergency light from the backup generator?" (inbox #2827 in bouncy-bunny). Answered: the red at both ends is the two stairwells' battery emergency lamps; the fire lights the left end alone, on the floor where it burns; the row with the lamps on is only for looking at the lamps, and the escape never shows it; the third row is the flash of an explosion outside.
- 2026-12-25, after that answer: "Hallway, before and now -- okay sure that looks good" (inbox #2827 in bouncy-bunny). An approval of the hallway as shown; met: in the game (`along-the-hallway.clip.webp`). Read as (the assistant's reading): doors, lamps and the red light at both ends stay as shown, the light not made weaker.

**The stairwells:**

- 2026-09-09: "elevator is non-functioning so we need to take the staircase down a few floors (not excessively many)." (the record M102, the finale's brief). Met on main; two hallways above the lobby (the record azure-bison).
- 2026-09-10: "we need a staircase, a mechanical looking floor for the staircase shaft." (the record svg-completion-and-selective-rejection-retention). Met on main by a floor of metal plate. **Not met by the model**, whose stairwell floor is stone tile: it says what the shaft is made of and names no pixel, so "model them properly" does not replace it. They have approved the stairwell with this stone since (inbox #2813, #2828 and #2829), so it stays: the pick, which the review item curly-walrus-cozy-lark puts to them.
- 2026-09-10: "one note on the stairs. they should zig zag sideways not back to front." · "the two staircases in the building are just one on the left side and one on the right side" (PLAYTEST-53). Met on main, and stays.
- 2026-09-10: "the inner stairs need to work as tiles and need to be walkable so they need to be actually 2.5D and be separated in handrail and stair tiles and landings" (PLAYTEST-54). Met on main; the model needs the rail apart from the steps too, since she walks between them.
- 2026-09-10: "staircase map one staircase one each side. each floor has two doors that can be entered which lead to the same hallway layout as above. bottom doors lead to lobby" (PLAYTEST-55), of their sketch. Replaced in one point by "I'm thinking we could have one stairway map only show one stairway (instead of both in the same map) and have their doors at the opposing ends." (PLAYTEST-55): two rooms with one staircase each. Met on main, and stays, the doors to the lobby at the bottom among it.
- 2026-09-12: "the stairways are also somewhat improved but the staircase floor graphic should be vertical lines for steps" (PLAYTEST-60). Replaced as to the look by "model them properly" (below).
- 2026-09-19: "the layout of the staircase is completely wrong" (PLAYTEST-81), with their map of it, then "the stairs look good." (PLAYTEST-83), "the stairwell graphics are solved." (PLAYTEST-84). Met on main: the layout and how she walks it stay.
- 2026-09-20: "maybe emergency (red?) lighting in the stairs?" (PLAYTEST-119 17). Met on main and in the model.
- 2026-10-18: "walking on the stairs should snap to 45 up or down angles -- if the movement is towards the left it should automatically snap to the angle that is 45 towards the left (up or down depending on which stair)" (inbox #783 in minty-lemur). Met on main; the modelled flights fall 53 degrees by their picture, a pick, while she walks as before.
- 2026-12-23: "the hallway, stairs, lobby, and basement use models" · "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). Met: in the game (`the-chase-mother.clip.webp`), a real room, and the earlier words on single pixels no longer bind how it looks.
- 2026-09-09: "some masked pursuers that run up the stairs that can be avoided by going into a corridor and letting them pass." (the record M102, the finale's brief). **Not kept** since the two hallways (the record azure-bison): the door takes her back into the corridor only if she turns as the stairs appear, and he never passes, since a fresh one comes each time she steps out; whether that is right is asked in the review item azure-bison. The modelled doors to the corridors have to be found at a run. That he runs up is replaced by "the man chases from the top floor" (below).
- 2026-09-19: "the masked man is floating in the stairwell" (PLAYTEST-84). Met on main; look at his feet on the modelled steps.
- 2026-10-18: "the guard in the escape stairwell should start charging when the player is at the end of the second stair" · "make the radius bigger to achieve the result -- don't place him higher up" (inbox #782 in minty-lemur), "player should have to run to the door" (inbox #764 in minty-lemur), and 2026-10-24 "it is the exception to the regular warning anyway" (inbox #803 in curly-moose). Met on main. From where he runs is replaced by "the man chases from the top floor" (inbox #2568 in frosty-elk), met: he comes down from the top floor as she steps through the door to the middle of his stairs (the record azure-bison).
- 2026-12-24, of the hallways and stairwell as models: "the wall side handrails end before the stairs?" (inbox #2800 in brisk-alpaca). Met in the model (commit c4ae7afc7, pull request #2778): the rail on the wall runs on past the steps to the door's frame, which they approve below. met: in the game (`the-chase-mother.clip.webp`). What they asked in the same words to see with the fire is in this record.
- 2026-12-25: "Handrails, old and new -- this is good" (inbox #2813 in spotted-otter), of the rail that runs on to the door, beside the one that ended at the last step. An approval; met: in the game (`the-chase-mother.clip.webp`).
- 2026-12-25: "Out of the stairwell (clip) -- looks good" (inbox #2813 in spotted-otter), of the clip of her leaving the stairs that the fire shuts, on the model. An approval; met: in the game (`she-meets-the-fire.clip.webp`, where she leaves by the door, and `along-the-hallway.clip.webp`, the lit end she comes out at).
- 2026-12-25, of the clip of her coming out of the burning stairs into the hallway whose end the fire lights (commit c6c6f1548): "Out of the stairwell (clip -- looks good" (inbox #2829 in bouncy-bunny). An approval; met: in the game (`she-meets-the-fire.clip.webp`, where she leaves by the door, and `along-the-hallway.clip.webp`, the lit end she comes out at).
- 2026-12-25, of the handrails old and new (commit c6c6f1548): "Handrails, old and new -- new looks good" (inbox #2829 in bouncy-bunny). An approval of the rail that runs on to the door's frame; met: in the game (`the-chase-mother.clip.webp`).

**The fire:**

- 2026-09-09: "there might be a fire on one staircase forcing us to use the other staircase (all buildings have two egresses)." (the record M102, the finale's brief). Met on main.
- 2026-09-10: "that way having a fire on the stairs forces you to enter a floor hallway and walk to the other end." (PLAYTEST-55), and 2026-09-19 "there should be a fire on the left like it is right now" (PLAYTEST-94). Met on main; where it burns follows the two hallways: "two hallways forced left side first which has a fire" (inbox #2568 in frosty-elk), met (the record azure-bison). It has to read as a way shut.
- 2026-10-17: "The fire in the house moved one floor down from what it was before breaking the escape sequence left right left which existed before." (inbox #741 in fluffy-kestrel). Replaced by the two hallways.
- 2026-12-14, of the burning building outside: "the fire looks good. only thing is the glow on the wall has a hard edge at the tile boundary" · "maybe let it fade out faster" · "also one flame type is not moving at all?" (inbox #2283 in teal-magpie), "fir looks good. (the animation one)" (inbox #2293 in teal-magpie). Met there; the stairs' fire takes that fire, its light soft and with no edge, every flame moving.
- 2026-12-24, of the hallways and stairwell as models: "Also, can you show how it looks like with the fire?" (inbox #2800 in brisk-alpaca). The stairwell's pictures were shown to them (the page, commit c4ae7afc7), and the hallway lit by the fire in the clip of her leaving the stairs, which they approve (this record); met: in the game (`she-meets-the-fire.clip.webp`).
- 2026-12-25: "is the fire in the stairwell the same as in the building fire?" (inbox #2813 in spotted-otter). Answered: yes, the same pictures as the burning building's.
- 2026-12-25: "there is one flame behind the pole of the upper stairs that looks odd behind it -- maybe let's move that in front of the pole?" (inbox #2813 in spotted-otter). That flame is drawn in front of the post of the upper railing (below).
- 2026-12-25, of the clip of her meeting the fire (commit c6c6f1548): "She meets the fire (clip -- the pole from the stairs is still in front of the flames" · "maybe you put the wrong pole behind the fire. the pole at the bottom is now behind the fire when it should be in front" (inbox #2828 in bouncy-bunny). Met in the model (commit 3cfa72bf2): the upper post is behind the flames and the bottom one before them.
- 2026-12-25, of the new clip (commit 3cfa72bf2): "She meets the fire (clip), new -- nice!" (inbox #2828 in bouncy-bunny). An approval; met: in the game (`she-meets-the-fire.clip.webp`).
