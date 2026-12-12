# gentle-badger — The way across the street stays at every junction her routes cross · 2026-12-12

The player's words are inbox #2139 in curly-bison: a dog walker and a leaf blower cannot be placed so that no valid path is left while she is on the path.
That is about the route she can take, not about the thought a row raises. This record builds the route rule only; the entry's thought question (which thought a leaf blower beside the first
junction deserves under the dog walker's *cross*) was left to the queue entry gentle-badger.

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
- Used parks (24 cities from seed 61003 in steps of 41, days 2 to 14, one calm block used, 312 dawns a reading, 147 used areas calm that day; `tests/probes/used_park_spoilers.gd`): events standing in them 745 to 686 (-7.9%), spoilers 912 to 882, 33 of the 147 areas lose a spoiler (51 in all), no area is left with no spoiler, 1 area has nothing placed inside its ground (seed 61249 day 2, a one-cell park whose 2 spoilers become 1 and the one inside its ground goes), and 10 areas hold fewer spoilers than their grid has cells (0 on main; 652 cells offered on both). The suite's pinned city (seed 4242, its one-cell park at block (1,4) used) loses its only spoiler on days 5, 7, 11 and 13. `test_spent_park`'s six cities (14040 + 37 i) on days 3, 6, 10 and 13: events in the used areas 57 to 43, spoilers 73 to 60 over 12 areas, none emptied.
- The gate (his-side walker, day 1, 450 walks): 47 to 36 walks with a leaf blower's noise landing under the dog walker's thought.

**Goldens re-recorded** by the plan the rule changes: `tests/fixtures/observed_run_log.txt` line 80 (the escape-free day's plan events: homeless yeller 6 to 2, leaf blower 12 to 11; no other line moves) and the day 10, run seed 2 walk in `tests/test_route_rig.gd` (its first 30 samples are unchanged and she is routed another way from the 31st; the printed walk is identical on CI's x86 runner and on arm64).

**A used park loses a spoiler where the rule leaves its cell no tile, and nothing replaces it.** `DawnSpoilers` stands a spoiler on the nearest tile of its cell that keeps her line and a way across, and a cell with none stands without one. That meets "a used park is shut by the events placed in it" (PLAYTEST-140 8) in the counts above; the conflict is on the board and the rule is built as asked until it is answered. No row that counts against no line is offered in its place (a fallback built for the purpose, a pigeon flock, was removed). `tests/test_events_scheduler.gd` holds its pinned one-cell park spoiled on nine of thirteen days (ten before) and excuses the quietest-block check on a day a used block has no spoiler at all; both return to their old pins if the answer keeps the park spoiled.

**Rejected.** Asking every box the route tree lists, walked or not; the whole far sidewalk as the far column; a repair after placement (closures and events are checked before they are accepted).

**Still open elsewhere.** At the time of this record 36 of 450 walks still met the leaf blower's noise within three seconds of the dog walker's thought; the quiet ground built under the entry gentle-badger (`tools/decisions.sh gentle-badger`) takes that to 0 and closes the entry.
