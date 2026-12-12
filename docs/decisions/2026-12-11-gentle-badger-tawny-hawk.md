# gentle-badger — The way across the street stays at every junction her routes cross · 2026-12-12

The player's words are inbox #2139: a dog walker and a leaf blower cannot be placed so that no valid path is left while she is on the path.
That is about the route she can take, not about the thought a row raises. The entry's thought question (which thought a leaf blower beside the first
junction deserves under the dog walker's *cross*) is not settled here; it is stated at the end as still open.

**Built.** `WayAcrossRule`, a street rule beside `RouteLineRule`, over one shared ground, `RouteLineGround`:
- At every junction box a route crosses, or an end of the street her door opens onto, each sidewalk of each route street is a line, carried straight on through the box. A line
  keeps **a way across**: a free tile of the column against the buildings across the street (the box's two far corners' two tiles on each end of the line axis, and the first
  `WAY_ACROSS_FAR_TILES` = 2 tiles of the far sidewalk of each route street), joined over free tiles to the free ground the line survives on. Only a candidate that takes the
  last way across of a line that had one among what stands is refused, so a line the city's own ground leaves none refuses nothing. A box no route crosses is not asked.
- One flood per candidate and piece answers both rules; the ground is told the announced list once. `RouteLineRule` became a thin rule over the same ground (its flood moved out unchanged).
- Rows near different boxes are judged together: a candidate is asked every piece it touches, a piece at a time (`RoutePieceAsk`).
- **The park spoilers and the run's scars are asked both line questions** (`DawnContext.keeps_the_routes()`, a judge of its own because the scars run before the dawn's rules exist). This
  overrides the exemption recorded in minty-quail-jolly-toad and polite-tapir (the line rules are not asked of them). Masts stay exempt (inbox #684 in coral-lark); region doors deny nothing, since a door costs by design;
  the seals and the region wall are stood first and so are part of what rows are judged among.
- **The catalogue is held to the far column**: `EventDef.validate()` refuses a row that comes down a sidewalk toward her on foot, slower than she walks, whose line reach reaches
  `WAY_ACROSS_REACH_BOUND` (112 px, the distance from a sidewalk's curb edge to the far column). Only the dog walker (97.5 px) is held today.
- Tests are on stand-in grounds (`FakeRouteLineGround`) and on mocked cities, in the suites of the modules they test; the probe `tests/probes/way_across_measures.gd` prints the figures.

**Measured** (`docs/evidence/gentle-badger-way-across-2026-12-12/`, 40 cities, days 1 to 14, 560 city-days):
- Lines with no way across: 2761 of 110828 on main to 42 (the city's own ground).
- Placed: 56319 to 54996 (-2.3%), mostly the homeless yeller (5752 to 4590), the leaf blower (4884 to 4636) and the ice cream van (1553 to 1500). Met on a route 13791 to 13752; live inside the stream radius 8.73 to 8.48 a cell; on screen at once 0.951 to 0.925.
- Used parks: spoiled on 40 of 40; spoilers 284 to 277.
- The gate (his-side walker, day 1, 450 walks): 47 to 36 walks with a leaf blower's noise landing under the dog walker's thought.

**Goldens re-recorded** by the plan the rule changes: `tests/fixtures/observed_run_log.txt` line 80 (the escape-free day's plan events: homeless yeller 6 to 2, leaf blower 12 to 11; no other line moves) and the day 10, run seed 2 walk in `tests/test_route_rig.gd` (its first 30 samples are unchanged and she is routed another way from the 31st; the printed walk is identical on CI's x86 runner and on arm64).

**Chosen where the design was silent, open to overturn.** A spoiler the rule refuses on every tile of its cell left a used park with none on days 5, 7, 11 and 13 of the suite's pinned city, against
"a used park is shut by the events placed in it" (PLAYTEST-140 8). `DawnSpoilers` therefore tries the other rows of its pool in the cell and ends on a row that counts against no line (a pigeon flock);
pigeon spoilers rise from 53 to 75 over the 40 cities. The alternative, leaving the park unspoiled where nothing else fits, is the plainer reading of #2139 against PLAYTEST-140 8.

**Rejected.** Asking every box the route tree lists, walked or not; the whole far sidewalk as the far column; a repair after placement (closures and events are checked before they are accepted).

**Still open.** Which thought, if any, a leaf blower beside the first junction raises under the dog walker's *cross*, and which street that thought means. 36 of 450 walks still meet its noise within three seconds of that thought.
