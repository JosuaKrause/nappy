# minty-ibis — Benches, trees and people stand where they belong in a park · 2026-12-23


The second part of the entry's rule (steps 5 to 8 of its plan) without what stands in a park's middle, its flower beds, bins and lamps, which stay an item. It is also steps 19a, 19c and 19e of spotted-moose (one owner of a park's things, the benches with the park's people on them, the parks' trees); the trees of a wood wait in the entry's item on quiet squares and woods.

**The player's words** (inbox #2672 in round-heron), direct quotes: "park benches and playgrounds should go next to paths..."; "right now everything is just randomly placed"; "parks look good. long parks look good, too. ponds are fine, too". And of the bench beside a path that runs up the screen: "let’s also get vertical benches for North South paths" (inbox #2388 in jolly-otter).

**Built.**
- **`ParkFurniture`, one owner of what stands in a park**, handed the park's layout and a number from the city's seed, and held by the map (`CityMap.park_furniture()`). In its order: the open lawn, which is kept clear; the benches; the trees.
- **Benches from four sides**, 48 px long, each at the edge of a path, the open place or the sand and facing it: first one at the playground, then round the open place, then along the paths. Three in a park of one block, up to twelve in the largest. A bench is there with nobody on it, and is solid as wide as it stands, 28 px free round it to the park's edge and to the next bench.
- **Trees in groups**, the modelled oak, maple, birch, pine, beech and bush, at most ten for each block's worth of ground as before, off paths, sand, benches and the open lawn, the pine only by the edges.
- **People for a reason:** about half of the grown-ups on benches, the others at the sand, in pairs beside a path, or alone at the open place.
- **The animals and the dangers of a park** keep off the benches: the squirrels on the open lawn, a used park's things with her way free past each bench; a thing with no body narrows no way and only stands off a bench, and where a bench keeps the rolled thing out of sight of the way on, the narrowest that can stands there.
- **On day 12 nobody walks through a bench.** Who sits gets up to its front, and everybody the cordon lays a walk for is led round the benches (`way_round_the_benches()`).
- The 30 px bench seen from the front went to the archive of removed pictures.

**Measured.**
- Her walks, by the game's own `Stroller` over the real bodies from side to side of every park, three cities, days 3 and 11 (`tests/probes/minty_ibis_park_walks.gd`): 180 of 180 arrive and she never stands. No bench and no other body leave less than 28 px between them.
- Day 12 in five cities, the crowd of the park and the police walking and her by the same `Stroller`: she is out 2.2 to 3.7 s after the touch, the tape closes at 12 to 43 s, no step of anybody lies on a bench.
- A run saved on day 5 by the build before (save format 6) goes on on day 5, at her door, with the same events and closed streets, and its parks furnished anew. What stands in a park is not in the save.
- Beside pull request 2625's head on one machine in turn: the pages take 4.6 MB more (52.9 for 48.3), a park in view 0.7 to 3.3 more draws a frame (27.5 to 29.0, for 22.0 to 26.8), the frame 5.2 to 5.4 ms for 5.1 to 5.3, and the city's dressing at dawn no longer (0.83 to 0.93 s for 0.87 to 1.30).
- Over six cities and seven days, beside pull request 2705's head (`tests/probes/curly_marmot_days_beside_main.gd`), every row of the events stands as often, and every count of doors, sidewalk and lessons is the same; on day 2 she reaches 3063 of 4574 tiles of park and square, for 3065.

**Tried and left.**
- **A chaser stopped by a bench.** With the benches in the map's record of solid ground, a chaser running straight at her reached her behind a bench at 2 places of 200, without it at 200. So a bench stops her and no chaser, who runs over it. With the way round for a held chaser (the record golden-bunny), the game's charging dog, already set on her, gets round a recorded bench and reaches her at 180 places of 200, after about 5.5 s for 2.6; a dog waiting across the bench does not see her over it and moves at 3 places of 200. The benches stay out of the record for that second figure, and the pick is in the review item.
- One order of picking left small parks with two benches; several orders are tried now. Blocks of eight by eight, which only a test builds, have room for two.

**Proposed, not asked for:** 1.5 benches for each block's worth of ground, groups of two to five trees, a crown at most 24 px over the sidewalk, that half of the grown-ups sit, and that the swing keeps its picture.
