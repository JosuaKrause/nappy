# curly-walrus — The fallen house front is in the game, on all four sides of a house · 2026-12-26

**What was built.** The heap that shuts a street from day 4 on, and in the escape, is a wall of a house that stands there: the approved model of
`docs/evidence/curly-walrus-the-fallen-house-front-2026-12-25/`, off the north, the south, the west or the east wall, in the color of that house's
bricks, with the house broken open where the wall stood. The drawn debris segment is in the archive of rejected graphics. The fallen
wall behind the barriers of a street closed from day 12 on is not built: it needs ground closed to everybody between two barriers, as a road
dug up has, and houses that lose a wall before the seals are planned. It stays open in the item.

**How a fall is placed.** The standing houses say which of their walls could fall, and where (`CityFronts.falls()`): gap and heap both on the house, no
unit of its roof in the gap, no public building, not hers, none that burnt, and only a wall there are pictures of the house without: the open
fronts and the torn side edges end at three floors, so a higher house loses its north wall alone, whose gap shows no height
(`FallenWall.shows()`). The big building of four to six floors lost its other walls in the first version, a heap before a whole front.
A street a fall is drawn for takes the first with room, off the walk,
before no door and across no mouth; one with none is shut by another quiet picture. The same streets are shut either way, over 15 cities on
all 14 days and in the escape of each (`tests/probes/curly_walrus_fallen_fronts.gd`, beside a plan without houses): none is shut in one
alone. 1289 fronts fell on days 4 to 14, 331 north, 445 south, 340 west and 173 east, and 544 in the escapes, 192, 131, 141 and 80. Two of the 1289 and one of the 544 are north
walls of houses of four and five floors.
Each rule of where a heap may lie has a case on hand-laid streets with two walls to choose from (`tests/test_seals_fallen_fronts.gd`).

**South walls were rare**, since two bays with windows alone and no door beside them seldom come up. One house above every street running across is
dealt a front that can fall, before any front is drawn and for the run. It moved doors and fire escapes on those houses; a water main or a
skip beside such a door stands up to a few bays along, and on day 2 of the recorded run two more mains found room, in place of two crashes. Beside main before
restaurants ended at their house's corner, day 1 had one restaurant fewer; beside main since, none.
The escape of that run has 879 placements for 814: a street a fall was drawn for and no house can lose a wall on takes a picture of several bodies, a
row of burnt cars or barricades, where one heap lay (read off the code, not counted by row).

**Found in the running game, not by a count:** a heap off a west wall under a whole roof. The same house had lost its east wall on another street that
day, and a house shows one gap. No house loses two walls in a day now. The heap's house was searched for by the heap's middle, which the houses on both
sides of a street may share; `FallPlaces` keeps which walls the planner let fall, and nothing searches.

**One pair of pictures for six colors.** Each picture is rendered on a light and on a dark wall and cut into the bricks, laid in the color of the house, and the
rest, within 2 steps of 255 of the approved renders. Rejected: a picture for each color, about 5 MB for 0.84.

**Picks, open to the player's overturn:** the side edge is torn down to the heap at three floors and whole below that, as shown to them; no house of
shops loses its front; nothing marks beforehand the house that can.

**The heap casts its shadow as the works fence does**, one picture of the shadows' page cast by the event (`StreetLoop.Loop.shadow()`). Set aside:
a shadow as a part of the picture, laid by its own node, a second way for the same thing.

**The recorded walks** (`tests/test_route_rig.gd`) of days 6 and 10 are taken again: she goes the same streets, a step to the side of where she
went. Day 10's moved with the doors of the dealt fronts, day 6's with the falls (each is main's again with that one part taken out); day 12's is
unchanged.

**The saved scenes with posters name other cells of the same walls** (`scene-recipes/`, eleven of them: `task-07` to `task-14` and the two of
trailer and tearing). A sheet hangs on the bare brick between a front's windows and its door, so with the door of a dealt house moved to its end bay the
sheets hang in other columns, and a scene that named an old one ended at its start. No wall had fallen in any of them and no street was shut
otherwise. Each cell is the nearest free place on the same house, the sheets' kinds and number as they were. In `task-08-burnt-shell` the burnt
house is a dealt one too: its door, where the drawing is left, is 192 px farther east, so her walk ends before it and no longer goes past it, where
the robber who comes after the task caught her. In `tear-slide` she starts at the first of the moved sheets. Set aside: no fall for a
house with a poster, since a poster is put up anew each dawn wherever the front has a place, and no task hangs on one.

## What the player said of it

- "New: the fallen house front, on all four sides -- much better" (inbox #2876): the yes to the model as shown; it is in the game as it was shown.
- "New: the fallen house front, and the house it fell off -- why would there be bricks on the roof?" (inbox #2763 in spry-hedgehog): met, a wall that
  fell outward leaves none on the roof.
- "also what is the black pile of rubble?" (inbox #2763 in spry-hedgehog), of another heap: met here, the heap is bricks in the color of its house.
- "the one for the north wall looked good." (inbox #2800 in brisk-alpaca): met, unchanged but for the color.
- "The one for the South Wall doesn't read correctly" (inbox #2800 in brisk-alpaca): met, the front itself has fallen and its rooms stand open.
- "the East West ones have the rubble at the wrong position" · "The rubble goes where the gap would be on the ground" (inbox #2800 in
  brisk-alpaca): met, the heap lies a house's height below its gap (`west-and-east.webp`), held by `tests/test_building_falls.gd`.
- "Also I included a photo of an abandoned / broken house" (inbox #2806 in grassy-pelican): met, the windows beside the break are empty and dark
  and the lowest are boarded.
- "Doesn't matter if escape numbers changed. The original numbers weren't that good and are certainly not gospel" (inbox #2890): the escape's
  count is recorded anew.
