# merry-walrus — The cyclist's sending ask cuts its routes' halving search short: the events' bucket at the ask's tick 11.2 to 13.7 ms down to 4.0 to 5.9 ms · 2026-12-02

*(speckled-elk #1811, read as the normal game run natively; inbox #1869 in misty-chipmunk asks every open item continued; the item `name-the-events-spikes.md` of the entry, its first two bullets; the evidence is `docs/evidence/merry-walrus-cyclist-send-2026-12-02/`.)* The `cyclist` row's badge check (`EventDirector._has_a_route_while_its_badge_is_up()`) asks a place down her line and a route of two points of each of the spots she may stand on while the badge is up (69 at day 11 seed 67 tick 713, 34 at day 14 seed 4242 tick 1163), and sends him only when every spot has both. The route is asked whether `Navigator.trim()` keeps a leg of it, and the answer is read from the shortest sweep of it now.

**The lap** (headless, throwaway timing on main, the ask timed whole and in parts; `headless-laps.md`): the item named the price of a spot as the view `PendingWarning._down_her_line()` builds round her (`SpawnSiting.ask_in_sight()`). It is 0.26 ms of the day-11 ask. The ask's 10.9 ms is the 69 spots' routes, 8.9 ms: `trim()` sweeps a route's whole leg (from the place to a point as far past her as the place is from her) and, for the 35 of the 69 spots' legs a solid cuts (540 px on average), runs its halving search (`_farthest_along()`, nine sweeps of ever shorter shares), 6.9 ms of the 8.9. The places' search is 1.2 ms, the spots' enumeration 0.4. The refusal after a stretch with none (day 14 seed 4242, tick 1163) is the same: 12.5 ms in the lap, 9.8 of them the routes, 8.5 the halving search of 20 of 34 legs.

| | day 11 seed 67 (tick 713) | day 14 seed 4242 (tick 1163, a refusal) |
|---|---:|---:|
| ask whole, main | 10.9 ms | 12.5 |
| of it the routes, main | 8.9 | 9.8 |
| ask whole, change | 2.6 | 3.1 |
| of it the routes, change | 0.56 | 0.59 |

**The cut.** The ask reads only whether `trim()` keeps two points of the route, which is: the whole leg's sweep is open, or one of the shares the halving search tries is (a half, a quarter, down to the last of at most a pixel; the search's `low` is above zero exactly then). `Navigator.keeps_a_leg()` asks the shortest of those shares first, a sweep of at most a pixel and the body's reach, which is open wherever the mover stands in the clear, and so answers true after one short sweep; where it is not open it asks each of the others in turn, so a refusal costs what it did and the answer is `trim()`'s whatever the ground (the answer is an or of sweeps, and an or does not depend on the order it is read in; no sweep is assumed to imply the next). The director calls it in place of `trim(...).size() < 2`. Nothing is spread over ticks, no spot is skipped and the spots are asked in the order they were.

**Measured** (windowed `--route` walks, 75 s, main, change, change, main, load 0.22 to 0.48 a core, `machine-quiet.py` beside each run; `windowed-events-bucket.txt`): the events' bucket and the frame at the ask's tick.

| | day 11 seed 67 (tick 703) | day 14 seed 4242 (1153) |
|---|---:|---:|
| `events`, main | 13.7, 12.2 ms | 11.2, 12.2 |
| `events`, change | 4.5, 4.0 | 5.9, 5.2 |
| frame, main | 20.2, 18.3 | 16.9, 18.2 |
| frame, change | 11.8, 11.2 | 11.9, 10.9 |

The change's largest events frame of each run is 4.5, 4.1, 7.0 and 6.8 ms (the poster crew's first siting at tick 967 on day 14, which this does not touch). The dawn's cost is unchanged (1184 to 1191 ms on day 11, 1084 to 1145 on day 14, main and change alike).

**Kept.** The `DP ` lines of `probes/director_placement_fingerprint.gd` are the same 3164 on main and on the change. The ask itself, printed at each call by a throwaway line in both trees, is the same call for call (frame, row, where she stood, direction, answer and the spot that refused last) in headless walks of day 11 seed 67 (one ask, answered yes, the cyclist sent), day 14 seed 4242 (three asks, each refused), day 11 seed 4242 and day 12 seed 1234 (none due); the run logs of those walks and of day 11 seed 1234 and day 12 seed 67 are the same line for line (`ask-lines.md`; one line of day 11 seed 1234, the robber chase's wall-clock `she ran 1.3s`, differs between two runs of main too). `probes/merry_walrus_cyclist_send.gd` asks both the old question and `keeps_a_leg()` of 330 642 routes on cities of seeds 4242, 67 and 1234 with the closures of days 5 and 11 laid down (the cyclist's route down her line from every second walkable tile in eight directions, and 20 000 random routes of random length per city, which meet solids the first kind seldom does): 318 550 keep a leg, 12 092 do not, none answers differently. `test_world_passability.gd` gains a case that stands the start at each half pixel from a wall, down legs from half a pixel to 190 and holds `keeps_a_leg()` to `trim()`'s answer; it fails under three mutations (the shortest share asked at two pixels, only the whole leg asked, the shortest share a quarter of what it is).

**What is left.** The ask is 2.6 to 3.1 ms in the lap, a windowed events frame of 4.0 to 5.9 ms and a frame of 10.9 to 11.9 ms: the places' search (`PendingWarning._down_her_line()`'s candidate loop, 1.2 ms, about 4.7 candidates a spot at 3.8 us each), the spots' enumeration (0.4 ms), the routes' short sweeps (0.56 ms) and the view each spot builds (0.26 ms).

**Rejected or left out.** (0) *A view built once per spot cell and its ground shared between neighbouring spots* (the item's own suggestion): the view is 0.26 ms of 10.9; it is not where the time is. (1) *Asking only the shortest share* and dropping the loop that asks the rest: the same answer on every route measured, since a sweep that is open for a share is open for a shorter one along the same line, but the sweep's tile walk has a tie rule at a tile's corner (`is_equal_approx`) that was not shown to keep that, so the rest are asked where the first is not, which is only the refusal's price. (2) *Spreading the ask over ticks*: it changes when the cyclist arrives. (3) *The out-of-sight rule asked once for the offsets every spot shares*: the view round her is a rect round her, so which candidate offsets are out of sight is the same at every spot, but the direction is arbitrary and the offsets are not exact floats, so a boundary case could answer differently; 1.2 ms was not worth a proof.

**Layer.** The cut is in the world layer (`Navigator`, `src/world/`), and the caller is in the simulation layer (`EventDirector`): a layer above reading one below through its method.

**Not run.** A played campaign; more than one round of windowed runs per tree and order; windowed runs of other days and seeds (the walks of days 11 and 14 are the two the item names).
