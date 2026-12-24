# The bins in the game follow the day's decline

**What the player gets:** bins on the sidewalks and in the parks that are nearly empty on the first days and overflow on the last ones, the same way the ground cracks, the litter lies and the fronts shutter as the city falls apart.

**The player's words it rests on:** "The garbage bin can be basically empty in the beginning and once the city starts to fall apart we can have them overflow with trash" (inbox #2454 in bouncy-finch).

**It covers:** each bin of the game is drawn in the state `Tuning.degradation_for(day)` gives it, from the pictures in `docs/evidence/spotted-stork-the-bin-filling-2026-12-20/renders/`: `bin_empty`, `bin_half`, `bin_full`, and `bin_over_a` to `_c` with the trash on the ground, `bin_trash_a` to `_c`, which is laid with the ground, under everybody's feet. That bin, with twelve slats and half a can so that its filling shows, replaces the one of the furniture's folder in every state. The curve is zero before day 5 and rises to 1.0 on the last day, 14, like every sign of decline (`docs/CITY.md`, "The city degrades"). Nothing but the picture changes: the bin has a body, as wide as the stroller, which stays the same in every state (a state alters none); the trash on the ground has none; the bin takes no tile's cost and makes no noise, so no route, no closure and no event reads a state. How a state is chosen is this item's pick, open to the player's overturn, and the pull request names it with the words read: the picks are that the bin is basically empty until the city starts to fall apart, that is on the days before day 5, when the curve is zero, that it is half full and more only after that, the later states coming in as the curve rises, with a roll fixed for each bin as for each cracked tile (the same bin shows the same state on the same day every time), so that two bins on a street are not in step, and that the overflow with trash on the ground comes only in the last third of the curve.

**Files:** `fixture_sprite.gd` and `city.gd` (step 14 of the plan of spotted-moose), where the bin stands as a fixture, and the state's choice beside `GroundTiles`'s cracks and `CityDecals`'s litter, which read the same curve. **Waits on:** step 13 of the plan of spotted-moose (item the-bin-stands-nearly-empty), which puts the bins into the game, nearly empty; where each bin stands is that plan's. Its check: days 1 to 4 every bin empty, day 14 some overflow, the foot the same on every day. Shown: one bin on days 3, 8 and 14.

**Constraints.** The drawing reads the day through the one curve and invents no second one (`docs/CITY.md`: the signs of decline read one curve, so that the city degrades as one thing); a bin off the drawn view is not redrawn (`DrawnView`, the skill cues), and the picture is kept only near the camera as the plan's fixtures are.

**What is judged:** by the player, in the game, over a run: whether the bins tell the decline, nearly empty at first and overflowing when the city falls apart.

## What the player said of it

- 2026-12-19: "The garbage bin can be basically empty in the beginning and once the city starts to fall apart we can have them overflow with trash" (inbox #2454 in bouncy-finch). Open.
- 2026-12-23, of a park with flower beds, bins and lamps: "I prefer the right one (with flower beds and lamps, too)" (inbox #2735 in pebbly-hawk). Met in the parks.

**Rules of theirs that hold for it:**

- Of every model: "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten); "but yeah don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron). It goes in once it is built, reviewed and green, with no yes waited for (inbox #2785 in velvet-sparrow), and is shown beside new models alone: "why do you keep adding small things?" (inbox #2752 in calm-gecko).
