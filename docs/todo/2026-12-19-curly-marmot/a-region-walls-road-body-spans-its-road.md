# A region wall's road body spans its road

**Step E2 of the plan.** A wall's three bodies stand on the middles of the bands and are 64 px wide, which leaves two holes of 40 px beside the road's body on a street running up of 80, 128 and 80 px, and she walks through the wall. The road's body spans its road, as a door's boom already does (`BodySpec.spanning()`), and its picture spans the road with it, with no guard on it, and stays 64 px deep, as today, so that it reaches over no alley's mouth. The holes left are 8 and 4 px beside the sidewalks' bodies.

**Files:** `src/routes/region_planner.gd`, `street_spread.gd`, `seal_planner.gd`, `src/events/data/event_catalogue.gd`; `tests/test_regions.gd`, `test_seals.gd`. **Waits for:** nothing. **She sees:** nothing.

**Check:** on the fixture of the player's widths no strip of 28 px lies across a walled or sealed street; on the game's lattice every wall stands as today. **city** and **events** govern the files.
