# merry-walrus — The park cordon is set out from a ground swept at the dawn, its walks laid by a bounded search: day 12's ticks of 6 to 12 ms down to 2 to 6 ms · 2026-12-02

*(speckled-elk #1811, read as the normal game run natively; inbox #1869 in misty-chipmunk asks every open item continued; the item `place-the-task-in-pieces.md` of the entry, its second bullet; the evidence is `docs/evidence/merry-walrus-park-cordon-2026-12-02/`.)* Layer: `src/resistance` (the cordon, its ground, the happenings), with a bounded search in `src/world` (`Navigator`), one scan in `src/city` (`CityMap`) and reads in `src/events/model` (`WalkEvents`, `EventPlan`, `DayReach`).

**The lap** (headless, throwaway timing on main, `laps/`): the ticks of 5.7 to 6.7 ms before the cordon (seed 4242 ticks 393 and 420, seed 67 tick 2296, seed 1234 tick 1078) were `ParkCordonGround.outside()`, a sweep of the whole city made again at each ask; the set-out tick (seed 4242 tick 624) was 11.8 ms on main: the officers' walks 5.8 ms (a leg's search round the whole park outside it, then the edge row's walk, which is the one taken when the outside is no shorter), the gap 3.8, the close 1.4, the way out 0.4, the escorts 0.3.

**The cut.** (1) `ParkCordonGround` holds a `KeptWalkField`: the sweep is made at the dawn with the park shut and made over (`WalkFieldRepair`) for ground a unit's draw has shut since; `DayReach.times_shut_more()` says whether any was, so a tick near the park asks nothing while none was. (2) `ParkCordon._way_round()` asks the edge row's way first and the way outside the park only as far as it could still be shorter (`Navigator.path_within()`: no tile deeper than the bound's tile steps plus three is gone on from). (3) The gap: the stretches' distances are worked out once for the sort; `WalkEvents.is_clear_at()` asks only the plans that keep ground clear (`EventPlan.keeps_ground_clear_of_it()`), their clearances kept for the figure's width; `CityMap.reaches_calm_outside()` stops at the first calm tile reached.

**Measured** (headless laps, one run each; `laps/`):

| | main | change |
|---|---:|---:|
| seed 4242, ticks 393 and 420 | 6.7, 6.7 ms | under 2 (not printed) |
| seed 4242, set-out (tick 624) | 11.8 | 6.5 |
| seed 1234, tick 1078 | 5.7 | under 2 |
| seed 1234, set-out (1214) | 5.7 | 4.5 |
| seed 67, tick 2296 | 6.5 | 2.1 |
| seed 67, set-out (2422) | 5.7 | 4.9 |

The dawn's "day 12 started in" is 1211, 1327 and 1149 ms on main and 1214, 1325 and 1149 on the change: the one sweep is within the spread of a start.

**Placement kept.** `probes/cordon_placement_fingerprint.gd` prints the same 21609 `CP ` lines and `probes/director_placement_fingerprint.gd` the same 3164 `DP ` lines on main and on the change (`placement_checksums.txt`; the lines are in the two `..._same_on_main_and_change.txt` files). Dropping the `EDGE_ROW_SLACK` from the bound changes 4168 `CP ` lines, so that probe holds the choice between the two ways; no suite does. Suites: `test_navigator_path_within.gd` and `test_city_map_calm_reach.gd` (new), `test_park_cordon_ground.gd` (rewritten over a recording held field and one real one), and `test_park_cordon.gd`, `test_walk_events.gd`, `test_event_plan.gd`, `test_day_reach.gd` and `test_kept_walk_field.gd` gain cases, each shown failing under a mutation of what it holds (the bound's rounding room, the depth stop, the clearance cache's width reset, the subset's growth, the calm scan's rect, the ground's shut park, the dawn's ask, the gate, the count and `forget()`).

**What is left.** The close's timing (1.4 ms on seed 4242, `_first_seen_along()`), the officers' walks on seed 4242 (1.9 ms), the gap's 2.2 to 2.5 ms; and the windowed walks.

**Rejected or left out.** (0) *Spreading the setting-out over ticks, or a sweep resumed across ticks*: changes when the officers stand, so it is not a cut that keeps the placement. (1) *Caching each row's clearance for each plan*: no gain in the lap. (2) *The legs read at the dawn*: they depend on where she stands at the touch.

**Not run.** The windowed `--route` walks of seeds 4242, 1234 and 67 with `machine-quiet.py`; the run log's `contact`, `roll` and `ahead` lines of `--route` walks, main against the change; a played campaign.
