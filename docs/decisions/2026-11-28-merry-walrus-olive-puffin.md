# merry-walrus — The park cordon is set out from a ground swept at the dawn, its walks laid by a bounded search: day 12's ticks of 6 to 12 ms down to 0.6 to 2.1 ms before the cordon and 5 to 8 ms at its set-out · 2026-12-02

*(speckled-elk #1811, read as the normal game run natively; inbox #1869 in misty-chipmunk asks every open item continued; the item `place-the-task-in-pieces.md` of the entry, its second bullet; the evidence is `docs/evidence/merry-walrus-park-cordon-2026-12-02/`.)* Layer: `src/resistance` (the cordon, its ground, the happenings), with a bounded search in `src/world` (`Navigator`), one scan in `src/city` (`CityMap`) and reads in `src/events/model` (`WalkEvents`, `EventPlan`, `DayReach`).

**The lap** (headless, throwaway timing on main, `laps/`): the ticks of 5.7 to 6.7 ms before the cordon (seed 4242 ticks 393 and 420, seed 67 tick 2296, seed 1234 tick 1078) were `ParkCordonGround.outside()`, a sweep of the whole city made again at each ask; the set-out tick (seed 4242 tick 624) was 11.8 ms on main: the officers' walks 5.8 ms (a leg's search round the whole park outside it, then the edge row's walk, which is the one taken when the outside is no shorter), the gap 3.8, the close 1.4, the way out 0.4, the escorts 0.3.

**The cut.** (1) `ParkCordonGround` holds a `KeptWalkField`: the sweep is made at the dawn with the park shut and made over (`WalkFieldRepair`) for ground a unit's draw has shut since; `DayReach.times_shut_more()` says whether any was, so a tick near the park asks nothing while none was. (2) `Navigator.path_round()` (the cordon's `_lay()` asks it) asks the edge row's way first and the way outside the park only as far as it could still be shorter (`Navigator.path_round()`: no tile deeper than the bound's tile steps plus three is gone on from). (3) The gap: the stretches' distances are worked out once for the sort; `WalkEvents.is_clear_at()` asks only the plans that keep ground clear (`EventPlan.keeps_ground_clear_of_it()`), their clearances kept for the figure's width; `CityMap.reaches_calm_outside()` stops at the first calm tile reached.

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

**Placement kept.** `probes/cordon_placement_fingerprint.gd` prints the same 21609 `CP ` lines and `probes/director_placement_fingerprint.gd` the same 3164 `DP ` lines on main and on the change (`placement_checksums.txt` holds each set's sha256 on both trees; the lines are printed again by the probes, as the evidence README says). Dropping the `EDGE_ROW_SLACK` from the bound changes 4168 `CP ` lines, so that probe holds the choice between the two ways, and so does `test_navigator_path_round.gd`: `Navigator.path_round()` (the choice, lifted out of the cordon so that it is handed to nothing private) is asked on a hand-drawn yard with the slack set to exactly the way outside's extra length (laid outside), a pixel under it (the edge row's), a pixel over it, far over it and none; it fails with the comparison made `>=` and with the slack cut by a tile. The bound's tight case is `test_navigator_path_within.gd`'s way that ends on the near edge of its tile (8 points, 6.5 tiles, found with the room of 3 tile steps and 2, lost with 1). Suites: `test_navigator_path_within.gd`, `test_navigator_path_round.gd` and `test_city_map_calm_reach.gd` (new), `test_park_cordon_ground.gd` (rewritten over a recording held field and one real one), and `test_park_cordon.gd`, `test_walk_events.gd`, `test_event_plan.gd`, `test_day_reach.gd` and `test_kept_walk_field.gd` gain cases, each shown failing under a mutation of what it holds (the bound's rounding room, the depth stop, the clearance cache's width reset, the subset's growth, the calm scan's rect, the ground's shut park, the dawn's ask, the gate, the count and `forget()`).

**Measured windowed** (`--route` walks of day 12, 75 s, main, change, change, main; seed 67 again with 150 s since its rig reaches the swing after 75 s; `machine-quiet.py` beside each run, load 0.26 to 0.50 a core, never under the 0.25 bar; `windowed-resistance-bucket.md`): the resistance's bucket and the frame at the named ticks, two runs of each tree, main's two first.

| tick | resistance, main | resistance, change | frame, main | frame, change |
|---|---:|---:|---:|---:|
| seed 4242, 383 | 6.8, 8.2 ms | 1.4, 1.5 | 13.4, 15.2 | 8.4, 8.8 |
| seed 4242, 614 (the set-out) | 12.0, 13.5 | 6.5, 8.0 | 41.8, 42.3 | 36.5, 38.6 |
| seed 1234, 1068 | 5.7, 5.9 | 0.7, 0.6 | 15.8, 28.5 | 7.6, 7.4 |
| seed 1234, 1204 (the set-out) | 5.9, 5.8 | 5.0, 5.0 | 35.4, 34.7 | 35.6, 35.5 |
| seed 67, 2286 | 6.3, 6.5 | 2.1, 2.1 | 17.3, 14.3 | 10.3, 9.4 |
| seed 67, 2412 (the set-out) | 6.3, 6.3 | 5.0, 5.3 | 35.0, 36.5 | 32.5, 34.8 |

The events' bucket at these ticks is 0.8 to 1.3 ms on both trees. The set-out's frames are 32 to 42 ms with the record's named buckets under 20 ms in all: the rest is not named and is the same on both trees, which is why seed 1234's frame at its set-out does not fall (35.4 and 34.7 against 35.6 and 35.5) where its resistance bucket does by about 0.8 ms, and why seed 67's falls by 2.5 ms and seed 4242's by 4 to 5 ms against buckets 4 to 6.5 ms lower. What the cut takes off a frame is the resistance's own time: the ticks before the cordon are 5.7 to 8.2 ms down to 0.6 to 2.1 and their frames fall with them. The resistance's bucket is over 2 ms in 3 frames of the 75 s on seed 4242 on main and 1 on the change, 2 on seed 1234 on main and 1 on the change. The dawn's "day 12 started in" is 1233 and 1186, 1331 and 1299, 1132 and 1115 ms on main and 1190 and 1199, 1315 and 1304, 1132 and 1134 on the change.

**The run log's `contact`, `roll` and `ahead` lines** of the same walks (`run-log-lines/`) are identical on both trees for seeds 1234 and 67 (15 to 22 lines each). Seed 4242's differ by one pixel on two lines (a loose dog coming at her from 396 or 397 px, a robber sent after her from 201 or 202 px), and the two runs on main differ from each other by the same pixel: the walker's moment, not the change.

**What is left.** The close's timing (1.4 ms on seed 4242, `_first_seen_along()`), the officers' walks on seed 4242 (1.9 ms), the gap's 2.2 to 2.5 ms; the set-out's frame, 32 to 42 ms windowed with under 20 ms of it named.

**Rejected or left out.** (0) *Spreading the setting-out over ticks, or a sweep resumed across ticks*: changes when the officers stand, so it is not a cut that keeps the placement. (1) *Dropping the cache of each plan's clearance for the last width asked* (`WalkEvents._clearances`): kept, since it gains. A throwaway lap of 84 asks of `is_clear_at()` over a 320-plan walk of day 12's rows (207 of them keep ground clear), headless: the whole walk 61 ms, only the plans that keep ground clear 55, with their clearances cached 26. The game asks one candidate at a time until one stands clear, so what it gains in a set-out is a fraction of that. (2) *The legs read at the dawn*: they depend on where she stands at the touch.

**Not run.** A played campaign; more than one round of windowed runs per tree and order; a quiet machine (all 16 windowed runs had a load over the 0.25 a core bar).
