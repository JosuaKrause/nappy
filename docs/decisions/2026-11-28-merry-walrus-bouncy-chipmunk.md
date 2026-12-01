# merry-walrus — The reach answers after a draw by a search from home, a circle's paths are kept, and the neighbor's roads are listed at the dawn · 2026-12-01

**Found.** The touch of a mark places the task in one physics callback (`ResistanceDirector._begin_step()`, the frame record's `resistance` bucket), and a headless `--route` walk on main shows the frames. Timed step by step (temporary timers inside `DayReach` and the director, not kept; seed 12345, two walks at a time, so the milliseconds are inflated), a touch's frames were mostly floods and repeated walks:

- **`DayReach.reaches()` floods the whole city again at the first question after a unit drew** (`shut_more()` sets it stale): 33 to 49 ms in that run, once or twice a touch (day 8's touch flooded twice, between two asks of the paths over a circle).
- **`DayReach.paths_within()` walks the same circle again**: day 8's touch asked the circle of radius 1150px twice, 12 and 19 ms, the task's place and the door's frontage (`WayConfirmation` makes a new object for each ask, so the repeat is only visible in the reach).
- **Day 10's neighbor start** (`_send_the_neighbor_home()`): 85 to 104 ms in that run, of which the first `tiles_of_type(ROAD)` scan of the city was 19 ms (the walk is laid over the carriageways as well), two `walk_field` sweeps of the city (11 and 13 ms, one a pass), the scan of 10668 sidewalk tiles for a start 40 ms (about 1000 tiles in the band, each asked the siting's ground rules), and the units' draw along the walk 11 ms.
- **`_rig_her_route_for()`** is 1 to 9 microseconds on days with no rigged row, and 50 and 68 ms on day 11 and day 7 in that run.

**Built.** Cuts that change no placement:

- **A question after a draw is answered by a search from home, not by the flood, within the flood's own cost.** Ground only ever gets shut, so a tile the flood from before the draw did not reach is not reached now (no search at all), and a tile it reached is searched for from home over the same ground the flood walks (`DayReach._search_from_home()`, the tile graph's walkable tiles less what is shut, towards the tile as `way_from_home()` searches). The searches share an allowance of the tiles the earlier flood reached (about what the next flood costs); once spent, the next question floods again and the flood answers from then on. A search that finds the tile or exhausts the ground answers exactly as the flood would. A pick the builder made, open to overturn: the allowance is the earlier flood's key count, since a flood costs about its keys and a search about its tiles.
- **`DayReach.paths_within()` keeps the last four circles** until `shut_more()` shuts more ground, and answers the kept dictionary, which a caller reads and never edits (its two callers only read). `paths_over()` no longer builds the four steps as a literal in each loop pass.
- **The dawn lists the carriageway tiles** a day-10 neighbor will be laid over (`_ask_ahead_for_the_task_ground()`, beside the burnt-front scan it already asks ahead), so the scan is not made in the tick that reads the mark. The map keeps the list until it is repainted.
- **`_send_the_neighbor_home()` keeps the walk field of a pass when the next pass lays the walk over the same ground** (dictionary equality of the ground it was laid round); the second pass of a draw that shut nothing new skips a sweep of the city.

**Shown.** `tests/test_day_reach.gd` holds a told reach against a fresh flood over eight seeds of random barricades, a barricade on home included (1600 questions a round of four), the floods a counting stand-in for the tile graph is asked (one with the cut where the first question after a draw floods again), and the paths of a circle kept until more is shut. `tests/probes/director_placement_fingerprint.gd` prints 2359 `DP` lines on main (1791c00ac) and on the change, none different: every placement entry point of the director over three cities and days 1 to 14. `test_resistance_neighbor_walks`, `test_way_confirmation`, `test_resistance_reach_*` and `test_day_reach`: 14722 checks, no failure.

**Measured** (headless, `--route mark,task,calm,home --invincible --no-title --frame-record --no-save`, base 1791c00ac and head in turn, the order swapped each pair; the machine was busy for all of it, 0.4 to 1.3 load per core with other agents' Godot runs, so the milliseconds carry that and the pairs are comparable only roughly; `tools/machine-quiet.py` read before and after each run). The frame record's `resistance` bucket over the whole walk: the largest frame and the sum, milliseconds, base then head.

| walk | largest frame | sum |
|---|---|---|
| seed 12345 day 8 | 40.4, 11.3 | 112.0, 90.9 |
| seed 12345 day 9 | 23.8, 3.7 | 72.3, 52.0 |
| seed 12345 day 10 | 48.3, 36.8 | 114.2, 77.5 |
| seed 12345 day 12 | 29.8, 22.7 | 142.3, 108.3 |
| seed 777 day 8 | 33.1, 10.0 | 97.6, 59.6 |
| seed 777 day 9 | 18.2, 1.5 | 58.3, 43.2 |
| seed 777 day 10 | 46.9, 32.4 | 123.2, 96.7 |
| seed 777 day 12 | 21.0, 15.4 | 198.8, 129.9 |

On the head, a touch's timing (seed 12345, one walk at a time): day 8 8.6 ms and day 9 about 3 ms, no flood; day 10 33 ms with the neighbor 31.5 ms; day 12 20 ms, 18 of them the units drawn along the way's confirmation (`WayConfirmation`, `EventManager.draw_the_ground_round()`). Day 11's touch asks the mast candidates a dozen times: twelve searches of 0.1 to 0.8 ms and then one flood of 17 ms where main floods after each draw.

**Left** is the item `place-the-task-in-pieces.md`: the rigged row of day 7 and 11 (`EventsAhead.rig_her_route()` makes the day's placement context and scans the ground of the rigged row at the first ask, 50 to 68 ms; the dawn can ask it ahead as it asks the burnt-front scan, which needs a method on `EventsAhead`, a fenced file here), the neighbor's start (the scan of the sidewalk tiles' ground rules, one sweep of the city and the units' draw along the walk), the units' draw a way confirmation makes, and `DayReach.way_from_home()`'s unbounded negative answer.
