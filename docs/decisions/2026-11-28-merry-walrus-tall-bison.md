# merry-walrus — The poster crew's first siting reads the walk's plans at the walk's start: the events' bucket at the crew's tick 11.7 to 17.5 ms down to 6.7 to 9.7 ms · 2026-12-02

*(speckled-elk #1811, read as the normal game run natively; inbox #1869 in misty-chipmunk asks every open item continued; the item `name-the-events-spikes.md` of the entry, its third bullet; the evidence is `docs/evidence/merry-walrus-poster-siting-2026-12-02/`.)* The poster crew is sited ahead of her once a day at a fixed tick, among the walk's 270 to 420 plans, and every rule of the day's judge read each of those plans for the first time in that tick. The readings are made at the walk's start now.

**The lap** (headless, throwaway timing on main, `WalkSiting.lay_ahead()` split in its branch search and its judge, the judge's rules each timed; `headless-laps.md`):

| | day 8 seed 4242 | day 8 seed 1234 | day 10 seed 4242 | day 10 seed 67 | day 12 seed 4242 | day 12 seed 1234 | day 14 seed 4242 |
|---|---:|---:|---:|---:|---:|---:|---:|
| whole, main | 15.3 ms | 16.4 | 17.2 | 18.0 | 12.6 | 11.5 | 14.5 |
| of it the branch search (`_on_her_branch()`) | 2.7 | 0.3 | 0.7 | 0.8 | 1.0 | 0.1 | 0.5 |
| whole, change | 10.7 | 8.9 | 8.6 | 9.8 | 6.3 | 6.8 | 5.6 |
| the walk's plans read at the walk's start, change | 13.3 ms (335 plans) | 11.1 (318) | 9.6 (325) | 8.6 (305) | 8.7 (296) | 7.8 (274) | 8.3 (308) |

On day 8 seed 4242 the judge's 12.6 ms is `RouteSidewalkRule` 2.2, `OneSidewalkOpenRule` 4.1, `PacingOpeningRule` 0.2 and `RouteLineRule` with `StreetInvalidation.room_around()` the 6 left; the rest of the lay is the branch search, 2.7 ms of which `RouteTree.cells_ahead()` is 1.0. Every rule reads each plan of the walk once, kept by the plan's version, and the first offer among them makes all of it.

**The cut.** (1) `EventsAhead._prepare_for_what_a_unit_may_hand_her_walk()`, at the walk's start, asks `WalkSiting.read_the_walk_ahead()` once the crew's ground is prepared: the readings the rules keep of each plan are made then (`StreetRule.read_ahead()`, which `OneSidewalkOpenRule` and `PlanBoxes` already did). (2) `RouteLineRule` and `RouteSidewalkRule` make theirs in the same call, and cheaply: a plan's reading is which of the route's junction boxes (83) and walked sidewalks it reaches, and `RectBuckets` (`src/events/model/`) keeps those rects by the 512 px grid cells they overlap, so a plan's reach box (`EventPlan.reach_box()`, the box round where it stands and each corner of its route, grown by its reach and a pixel) is asked of the few rects in the cells it overlaps. A reading made whole answers false for a rect it was not asked of, which is exact: no rect outside the box can be touched. A plan that moves, or is made again, is read again by its version, as it was.

**Measured** (windowed `--route` walks, 75 s, main, change, change, main, load 0.25 to 0.55 a core, `machine-quiet.py` beside each run; `windowed-events-bucket.txt`): the events' bucket and the frame at the crew's tick.

| | day 8 seed 4242 (tick 736) | day 8 seed 1234 (706) | day 12 seed 4242 (1169) |
|---|---:|---:|---:|
| `events`, main | 17.5, 17.4 ms | 15.6, 14.9 | 11.7, 11.7 |
| `events`, change | 9.6, 9.7 | 8.5, 8.5 | 6.7, 7.0 |
| frame, main | 23.5, 24.7 | 21.2, 21.0 | 18.7, 18.9 |
| frame, change | 16.6, 18.0 | 14.3, 14.8 | 14.5, 15.2 |

**The dawn's cost** is the reading, 8 to 13 ms headless (the lines above); the log's "day N started in X ms" is 1632 to 1680, 1677 to 1684 and 1170 to 1171 ms on main and 1650 to 1663, 1702 to 1707 and 1175 to 1186 on the change, within the spread of a windowed start.

**Placement kept.** `probes/director_placement_fingerprint.gd` prints the same 3164 `DP ` lines on main and on the change (seeds 4242, 77, 90210 and 67). The run log's `ahead` lines of headless `--route` walks of day 8 (seeds 4242, 1234), day 10 (4242, 67), day 12 (4242, 1234) and day 14 (4242) are the same line for line on both trees, each with the crew's siting (`ahead-lines.md`). Suites: `test_rect_buckets.gd` (new), `test_event_plan.gd`, `test_route_line_rule.gd` and `test_route_rules.gd` gain a case each, each shown failing under a mutation of the thing it holds (the cell range's far edge, the route in the reach box, and the reading made whole with no rect asked); the placement, director, manager, scheduler, fire and unit-draw suites pass.

**What is left.** The search itself, 6 to 11 ms headless and a windowed frame of 14 to 18 ms: `WalkSiting._on_her_branch()` 3.7 ms on day 8 seed 4242 (1.0 to 1.5 of it `RouteTree.cells_ahead()`), `RouteLineRule` about 3.5 ms (its standing read of the list 0.8 ms a piece the candidate touches, its flood 0.6), `OneSidewalkOpenRule` 1.5, `RouteSidewalkRule` 1.2, `StreetInvalidation.room_around()` 0.4.

**Rejected or left out.** (0) *Asking each plan of each of the 83 pieces and each walked sidewalk at the walk's start*: 230 ms of the dawn on day 8 seed 4242, which is the whole cost moved at ten times its size. (1) *Spreading the reading over the ticks before the crew*: a per-tick budget that has to be told where the crew will come, and a tick each plan is read in that nothing else asks. (2) *Keeping the rules' announced list across the offers of one ask* (each location offered announces its list again, so the standing read is made again for each): a plan moved between two offers of the ask would be read stale from the kept list, which the per-offer announcement is there to prevent. (3) *Reading the plans of every siting at the dawn, not only where a unit may hand her walk a crew*: the day-3 fire's first siting was not measured and is not changed.

**Not run.** Windowed walks of days 10 and 14 (their crews are covered by the headless laps and the placement lines); a played campaign; more than one round of windowed runs per tree and order.
