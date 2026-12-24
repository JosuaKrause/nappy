# The rig does not loop at a checkpoint's hut

**Seen:** day 9, seed 4242, on the new streets. The rig crosses the district checkpoint by its north hut and is set down east of it, as its task asks. Calm lies south, so it walks down the sidewalk past the door's south hut, 78 px from it. A hut takes her in from 80 px: it is taken in, set down west, comes back by the north hut, and so on until its limit of holds ("stuck: ... the door at" in `m184_route_timing.gd`).

**The cause:** `RouteRigPlanner.door_tiles()` keeps the planner off every tile in a hut's reach but leaves the hut's own row open (its "crossing line"), so that the rig can go through a door. `_add_door_reach()` leaves that row open inside the junction box too, and to somebody walking across it, so a way straight down past the hut costs nothing where it crosses the row. A player walks one column further off, which is free.

**Seen also** (on `main`; found by reviews of pull request #2755, the new playground): day 12, on the way from the chalk mark to the swings, `stuck fast at (94,145) against the door at (92,145), holding her 3 times, skipping`, and the task is skipped. That is seed 3, 1 city of 9 in that pull request's count; seed 21 is held the same way. **Replay:** `tools/run.sh --seed 3 --day 12 --route mark,task --invincible`, and the run log's `route` lines. **To find out:** whether the cause is the one below, and whether a player walking to the swings is held at that door too or can walk past it. If a player is, that is a fault of the game and is filed as its own.

**What it takes:** the row open only to a step along it, not across it, which needs a cost that depends on the step's direction (`WeightedField`).

**Tried, and each spoils another walk:** charging the row inside the junction box (day 13, seed 4242, then runs out of day), and charging the rows of the door she has just left (day 13, seed 90210, then loops at another door).

**What is judged:** those three days and day 12 of seeds 3 and 21 walked to their end, and the rig's own suite (`tests/test_route_rig.gd`). Until then such a "stuck" line in a timing run on the three days above is read as the rig's, not the city's; the one on day 12 is not yet known to be either.
