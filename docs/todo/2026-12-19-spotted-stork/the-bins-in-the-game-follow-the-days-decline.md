# The bins in the game follow the day's decline

**What the player gets:** bins on the sidewalks and in the parks that are nearly empty on the first days and overflow on the last ones, the same way the ground cracks, the litter lies and the fronts shutter as the city falls apart.

**The player's words it rests on:** "The garbage bin can be basically empty in the beginning and once the city starts to fall apart we can have them overflow with trash" (inbox #2454 in bouncy-finch).

**It covers:** each bin of the game is drawn in the state `Tuning.degradation_for(day)` gives it, from the states of the first item. The curve is zero before day 5 and rises to 1.0 on the last day, 14, like every sign of decline (`docs/CITY.md`, "The city degrades"). Nothing but the picture changes: a bin has no body of its own that a state alters, takes no tile's cost, and makes no noise, so no route, no closure and no event reads it. How a state is chosen is this item's pick, open to the player's overturn, and the pull request names it with the words read: the picks are that the bin is basically empty until the city starts to fall apart, that is on the days before day 5, when the curve is zero, that it is half full and more only after that, the later states coming in as the curve rises, with a roll fixed for each bin as for each cracked tile (the same bin shows the same state on the same day every time), so that two bins on a street are not in step, and that the overflow with trash on the ground comes only in the last third of the curve.

**Files:** the bin's drawing among the furniture of step R1 of the plan of sandy-penguin (`src/city/scenery_drawer.gd` and the picture's own file), and the state's choice beside `GroundTiles`'s cracks and `CityDecals`'s litter, which read the same curve. **Waits on:** step R1 of the plan of sandy-penguin, which puts the bins into the game, and the first item's pictures; where each bin stands is the entry spotted-moose's.

**Constraints.** The drawing reads the day through the one curve and invents no second one (`docs/CITY.md`: the signs of decline read one curve, so that the city degrades as one thing); a bin off the drawn view is not redrawn (`DrawnView`, the skill cues).

**What is judged:** by the player, in the game, over a run: whether the bins tell the decline, nearly empty at first and overflowing when the city falls apart.
