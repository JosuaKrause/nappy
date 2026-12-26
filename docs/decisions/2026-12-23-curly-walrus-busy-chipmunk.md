# curly-walrus — The escape's basement, its steam and its rat are models · 2026-12-25

**What was built.** The basement is the approved model of `docs/evidence/curly-walrus-escape-basement-2026-12-24/`, whose README has what
each thing in it is for, in the running game (`docs/evidence/curly-walrus-the-escapes-basement-in-the-game-2026-12-25/`). It is one more
room of `BuildingRooms` (`src/interior/building_rooms.gd`), which the hallways and stairwells go through (the record
curly-walrus-sunny-ferret): one picture under her in place of the floor, the brick walls, the stair, the exit's door, the grates, the
puddle, the debris and the rat, and the rat that sits by the wall as a loop on top of it. The drawings it replaces are in the archive
(`docs/evidence/archive/rejected-graphics/the-escapes-basement-2026-12-25/`). The map's decals and the code that laid the grates are
gone, since nothing else used either.

**Nothing of play moved**: the map's floor and ways, the three vents (**three, one at each narrow place; the brief for this spoke of
two**), their periods, their warning, their body and cost, the exit, and the crossing animal's place, way, speed and fright. What lies on the floor
stops her nowhere, as before.

**A blow of steam says which part of it it is at** (`SteamLook`): wisps through the 1.2 s in which it warns, the full cloud for the 2 s in
which its body stands, and last puffs over an open passage: off the grate in 0.15 s, then thinning out, all of it in at most half of what lies between
two blows, which the vent's own period leaves (`EventPlan.rests_for()`: 0.8, 1.3 and 2.3 s). So the bare grate is seen between two blows of every vent. The event is gone the moment the blow is over, so
the puffs are a node of their own that the look puts beside it and starts then; a blow taken away before its time leaves none. **Rejected:**
keeping the event alive for its last puffs, which would have moved the clock the next blow is counted from and left a thing in the world that costs nothing and stops
nobody.

**Rejected:** the last puffs for 1.5 s at every vent, as the model's clip has them. They were still there at the next blow's first wisp at two of the three, so
those never looked open, and for half a second an open way could not be told from a shut one.

**The steam's pictures are half the size they are drawn at.** At the game's size no difference is to be seen beside the full-size ones, and they take a quarter of the room.

**The rat is a look of its own, not a row**: `EventCatalogue.building_rat()` is the alleys' `alley_mouse` with `RatLook`, so its numbers cannot drift from
the mouse's, and the alleys keep their drawn mouse. In the second in which it waits before it runs it sniffs, its nose up and down by its own clock, in the stance its
bound begins in, so that it sets off from any of these pictures.

**What it costs**, measured beside main (7d9a421b9) on one walk from the stair to the exit, three runs of each in turn, windowed at
1280 x 720: a frame takes **65 to 67 draw calls where the old drawings took 99 to 101**. The time of a frame and of a tick is the same within what
the machine varies from run to run. The page `escape_rooms`, held only while she is in the building, grows from 8.8 to 9.4 MB, and what the
city holds does not grow; as files the pictures are 0.2 MB.

**Picks, open to the player's overturn:**
- **A rat crosses, not a mouse.** They said "maybe some mice" (the record M102, the finale's brief), so this departs from their sentence: a
  mouse at its true size is five pixels long beside her and no animal to the eye.
- **The light over the basement** is (0.76, 0.77, 0.84) for (0.33, 0.34, 0.44), the one the approved pictures were laid under; the room's
  own picture is dark already.
- **The lobby keeps its old drawings** until its own item. The two never stand in one view: they are 64 tiles apart on the map and
  the door between them fades to black. What the basement's picture shows of the lobby, past the landing, is a strip of floor in the dark.

## What the player said of it

The doors are always under her, and all lights are out: the item the-whole-escape of the entry has both of their sentences. Both are met here: the exit and the stair's landing are in the room's picture, under her, and what light there is comes from three battery lamps and the exit's sign.

- 2026-09-09: "the main entrance of the building is barricaded so we need to go to the basement walk through the basement corridors to the service entrance. we can keep the events inside the house relatively minimal. maybe some mice." · "maybe some steam in the basement etc. once back on the street grid (emerging from the service exit on the side of the main building)." (the record M102, the finale's brief). Met: she goes through the basement to the service exit, with the steam (`from-the-stair-to-the-exit.clip.webp`). **The mice are not met**: a rat crosses in the mouse's place, the pick above.
- 2026-09-10: "a gloomy floor for the basement and raw brick walls. a puddle tile." · "an emergency exit door (the service entrance)." (the record svg-completion-and-selective-rejection-retention). Met: in the game (`at-the-puddle.webp`, `at-the-exit.webp`).
- 2026-09-10: "basement starts at the bottom (horizontal lines indicate a small stair leading down) top is the exit door" (PLAYTEST-55). Met: in the game (`from-the-stair-to-the-exit.clip.webp`), as the map has it.
- 2026-09-19: "the basement stairs are bad." (PLAYTEST-84), "basement stairs are just not stairs. at the very least use the one tile upward facing stairs we had earlier." (PLAYTEST-85), "can we just replace it with a full gray texture with dark gray lines every x pixels" (PLAYTEST-106). Replaced as to the look by "model them properly" (below): the stair is a flight that falls away from the eye, each tread seen with its edge (`from-the-stair-to-the-exit.clip.webp`, its beginning).
- 2026-09-19: "how would steam move? it doesn't make sense. have multiple fixed locations with steam that fully block the path and have them turn off an on in different intervals so it becomes a timing puzzle." (PLAYTEST-85), "there are only two steams and they are not blocking in any way they should go in the narrow hallways" (PLAYTEST-94). Met: three grates at the three narrow places, where and when they blew before; the cloud fills the passage from wall to wall.
- 2026-09-19: "the steam walks for some reason." (PLAYTEST-84), "the steam frequencies are too slow" (PLAYTEST-94). Met on main, and stays: a grate never moves, and the three blow every 4, 4.5 and 5.5 seconds.
- 2026-09-20: "it can be gloomy in the hallways and basement" (PLAYTEST-119 17). Met: in the game.
- 2026-09-24: "Let's make it a vent" · "Floor grate" (the record `docs/decisions/2026-09-24-M100-the-basement-vent-is-a-floor-grate-there-between-blows.md`), in place of a pipe she would have walked through. Met: the grates lie flat in the room's picture, blowing or not, and no pipe stands in her way.
- 2026-09-24: "splashing water (from the main break) or puffs of smoke (from the car crash) or steam (from the escape) should have (at least) a two frame animation to convey what they are better" (PLAYTEST-128 12). Met for the steam: a blow is 46 pictures. The other two are the street's.
- 2026-10-17: "The steam should have a stronger impact." (inbox #741 in fluffy-kestrel), and 2026-10-18 "Well you gotta time the vents that's the whole point. You shouldn't get through without timing it" (inbox #765 in minty-lemur). Met on main in its numbers: "Also accept it how steam is I will mention it again if I notice anything" (inbox #765 in minty-lemur). The numbers are untouched. One sees when a grate blows and when it rests, at every one of them (`one-blow.clip.webp`, at the one that rests the shortest); whether it reads at a run is asked in the review item curly-walrus-curly-lemur.
- 2026-10-17: "steam should be 40 to 50." (inbox #747 in woolly-penguin), and 2026-10-18 "Sure let's not replenish the meter in the basement it's a tense situation." (inbox #765 in minty-lemur). Met on main, and stays: what a blow costs and that the meter does not fall there are untouched.
- 2026-11-01: "close M100; file the visual defects as individual items." (inbox #931 in tiny-lark), one of which was the stains on the basement's floor drawn over her feet. Met: puddle, bricks, grates and the rat that sits there are under her wherever she stands (`at-the-puddle.webp`, `at-the-bricks.webp`).
- 2026-12-23: "the hallway, stairs, lobby, and basement use models" · "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). Met: in the game, a real room, and the earlier words on single pixels no longer bind how it looks.
- 2026-12-24, of the basement as a model: "this looks good" (inbox #2800 in brisk-alpaca). An approval; met: in the game.
- 2026-12-26: "it's a general rule that living entities should have some form of movement or animation. And also for some non living things" (inbox #2880). Met: the rat that waits sniffs (`the-rat-waits.clip.webp`), the one by the wall gnaws, and the steam never stands.
