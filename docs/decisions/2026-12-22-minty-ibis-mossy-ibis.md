# minty-ibis — Benches, trees and people stand where they belong in a park · 2026-12-23


The second part of the entry's rule (steps 5 to 8 of its plan) without what stands in a park's middle, its flower beds, bins and lamps, which stay an item. It is also steps 19a, 19c and 19e of spotted-moose (one owner of a park's things, the benches with the park's people on them, the parks' trees); the trees of a wood wait in the entry's item on quiet squares and woods.

**The player's words** (inbox #2672 in round-heron), direct quotes: "park benches and playgrounds should go next to paths..."; "right now everything is just randomly placed"; "parks look good. long parks look good, too. ponds are fine, too". And of the bench beside a path that runs up the screen: "let’s also get vertical benches for North South paths" (inbox #2388 in jolly-otter).

**Built.**
- **`ParkFurniture`, one owner of what stands in a park**, handed the park's layout and a number from the city's seed, and held by the map (`CityMap.park_furniture()`). In its order: the open lawn, which is kept clear; the benches; the trees.
- **Benches from four sides**, 48 px long, each at the edge of a path, the open place or the sand and facing it: first one at the playground, then round the open place, then along the paths. Three in a park of one block, up to twelve in the largest. A bench is there with nobody on it, and is solid as wide as it stands, 28 px free round it to the park's edge and to the next bench.
- **Trees in groups**, the modelled oak, maple, birch, pine, beech and bush, at most ten for each block's worth of ground as before, off paths, sand, benches and the open lawn, the pine only by the edges.
- **People for a reason:** about half of the grown-ups on benches, the others at the sand, in pairs beside a path, or alone at the open place.
- **The animals of a park** keep off the benches: the squirrels stand on the open lawn.
- **One rule for whatever a day puts into a park** (`ParkGroundRule`), asked by the units' draw and by the spoilers alike, and answered by `ParkFurniture`: her 28 px stay free past every bench, and no tree hides somebody 16 by 46 px standing there ("trees make it harder to spot events", PLAYTEST-58). A thing with no body narrows no way and only stands off a bench. What a tree hides is read from its outline, strips 8 px high (`ParkThings.tree_covers()`), held to the picture by its suite. A drawn row the rule refuses takes another tile or another part of the park; a spoiler whose cell has only hidden ground takes the tile hidden least; where a bench or a tree keeps the rolled thing out of sight of the way on, the narrowest that can stands there.
- **On day 12 nobody walks through a bench.** Who sits gets up to its front, and everybody the cordon lays a walk for is led round the benches (`way_round_the_benches()`).
- The 30 px bench seen from the front went to the archive of removed pictures.

**Measured.**
- Her walks, by the game's own `Stroller` over the real bodies from side to side of every park, three cities, days 3 and 11 (`tests/probes/minty_ibis_park_walks.gd`), every second park a used one with its things in it (nine of them, 46 solid things): 180 of 180 arrive and she never stands. No bench and no other body leave less than 28 px between them.
- **168 used parks** of 14 cities and eight days, 967 things without the playgrounds (`tests/probes/minty_ibis_used_parks.gd`): none is hidden by more than a tenth and no body stands under 28 px from a bench. Without the rule 134 were hidden by more than 60%, 36 of them by more than 90%, and a body stood too near a bench 43 times, 5 times in it: the first review found it, since the walks had been taken with no used park and only the spoilers were asked about benches. The same number of each row stands with the rule and without it. A quarter of a used park's tiles lie behind a tree.
- Day 12 in five cities, the crowd of the park and the police walking and her by the same `Stroller`: she is out 2.2 to 3.7 s after the touch, the tape closes at 12 to 43 s, no step of anybody lies on a bench.
- A run saved on day 5 by the build before (save format 6) goes on on day 5, at her door, with the same events and closed streets, and its parks furnished anew. What stands in a park is not in the save.
- Beside main (05fce8c45), one at a time on one machine: a park in view takes 1.0 to 1.8 more draws a frame (27.3 to 31.0, for 25.7 to 30.0) and the pictures in memory 3.3 MB more (70.4 for 67.1); a frame's time shows no difference outside the spread of the runs (3.7 to 5.6 ms, for 4.6 to 5.4, over 600 frames a park); the city's dressing at dawn takes as long (0.81 to 0.91 s, for 0.80 to 1.02), and so does the start of a day (2.4 to 2.8 s, for 2.4 to 2.5, days 1 and 11 of one city, six times each).
- Over six cities and days 1 to 14, beside the same main (`tests/probes/curly_marmot_days_beside_main.gd`, its list of days widened), every row of the events stands as often on every day, and every count of doors, sidewalk and lessons is the same; on day 2 she reaches 3063 of 4574 tiles of park and square, for 3065.

**Left for another step.** She herself, a child or a dog can stand behind a crown and not be seen; the marks over crowns are spotted-moose's.

**Tried and left.**
- **A chaser stopped by a bench.** With the benches in the map's record of solid ground, a chaser running straight at her reached her behind a bench at 2 places of 200, without it at 200. So a bench stops her and no chaser, who runs over it. With the way round for a held chaser (the record golden-bunny), the game's charging dog, already set on her, gets round a recorded bench and reaches her at 180 places of 200, after about 5.5 s for 2.6; a dog waiting across the bench does not see her over it and moves at 3 places of 200. The benches stay out of the record for that second figure, and the pick is in the review item.
- One order of picking left small parks with two benches; several orders are tried now. Blocks of eight by eight, which only a test builds, have room for two.

**Proposed, not asked for:** 1.5 benches for each block's worth of ground, groups of two to five trees, a crown at most 24 px over the sidewalk, that half of the grown-ups sit, and that the swing keeps its picture.
