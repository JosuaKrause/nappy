# What stands in the middle of a park, its flower beds, bins and lamps

**What the player gets:** in a park given one, a fountain that runs, a statue or a round bed stands in the middle, and the first benches stand round it and face it. Flower beds, trash cans and park lamps stand by the paths, and the lamps are lit from dusk.

**The middles, beds, bins and lamps are approved**, shown as pictures: of the large park, "I prefer the right one (with flower beds and lamps, too)"; then "small parks look good, too, honestly all variations can go in", narrowed to "well the small parks only if there is still a reason in the game for them to show up" (inbox #2735 in pebbly-hawk). Read as: today's parks of one block get the middles too, until the entry tiny-finch's sizes come (the orchestrating session's reading, open to correction).

**What it is:** steps 5 to 8 of the rule in [plan.md](plan.md), section 1, as far as they are not built, with what [plan-2.md](plan-2.md), section 1, adds. The benches, the trees and the people stand (`ParkFurniture`, `src/city/park_furniture.gd`, the one owner of what stands in a park; `ParkPeople`); everything here is laid by that owner, in its order. Left to build:

- **The middle.** Which park has a fountain, a statue or a round bed comes from the city's seed ([what-a-park-is-given.md](what-a-park-is-given.md)). The small fountain stands in a small park, the larger one in one of four blocks. The benches round it come first (plan-2, section 1, steps 2 and 7).
- **Flower beds** 8 px off a path, **a bin** at the end of every second bench, which is the streets' bin, and **lamps** 6 px off a path: one inside each way in, one at the open place, one about every 190 px where a park has them all along. A lamp is lit by the street lamps' own rules: at dusk, softly, and dark on the last night.
- **Trees in rows** belong to the paved quiet squares ([quiet-squares-and-woods.md](quiet-squares-and-woods.md)).

It takes over steps 19b (all but the gateposts) and 19d of spotted-moose; the bins, the beds, the slide and the seesaw have the bodies those steps give them.

**Waits for:** nothing. The pictures are in the game's art (`ParkThings`, `src/city/park_things.gd`).

**Constraints.** No bin, bed or lamp stands on a path or narrows one, and 28 px stay free past every body. No day holds more trees than ten for each block's worth of ground, since trees hide events (PLAYTEST-58). What stands here is told to `ParkFurniture`, so that `ParkGroundRule` keeps a day's things off it.

**Shown to the player:** a park captured from the game, with her in it.
