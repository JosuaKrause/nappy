# merry-walrus — Day 11's mast put up near the mark without the city's scans in the touch · 2026-12-01

The sixth change of the game's lag item (the player's ask is that the game is very laggy, speckled-elk #1811;
the item `place-the-task-in-pieces.md` is proposed, not asked for). On day 11, seeds 4242 and 67, the touch of
the chalk mark puts a mast up near it (`ResistanceDirector._add_a_mast_near()`) where no live mast stands where her
paths reach the circle round her, and that was 14 to 22 ms of a touch of 17 to 37 ms. The scan is now 0.7 to 1.7 ms
and the siting a millisecond or so less, the same mast at the same tile.

## What the laps found

Throwaway timings (headless `--route mark,task,calm,home`, never committed), main at `f558e52ed`:

- **The scan of the city's sidewalk and square tiles (8.0 ms on seed 4242, 18.5 ms on seed 67) was
  `MastSites.is_eligible()` asked with no door points**: it rebuilt `possible_door_points()` (every boundary
  segment of the city, its huts and gate) for each of the 24 to 29 tiles the circle's edge left it, 4.9 and
  15.0 ms of the scan. The door points are the same for every tile of a city (they are where a region door could
  stand, and the walls stand where `RegionPlanner.assign()` put them at generation), and `is_eligible()` takes
  them handed in for a caller that asks of many tiles. The walk of all 10 900 sidewalk and square tiles to find the
  51 to 56 of the circle's edge cost the other 2.5 to 3 ms.
- **The siting (`EventManager.queue_a_mast()`, 6.1 ms and 3.3 ms) is the day's rules asked of the candidates among
  the walk's 345 plans.** The step of the last rule, `OneSidewalkOpenRule`, which also weighs the room round a
  candidate, took 5.3 and 1.6 ms. The siting is the day's kept one (`EventsAhead._siting`), its one-time scans
  already done by the dawn's ask (`prepare()` is 30 to 50 us in the touch), so none of it is a scan a dawn ask
  could have done. Of the 5.3 ms, about 2 ms is `StreetInvalidation.room_around()` (the gap of the candidate to each
  of 350 placed plans), 0.8 ms the rule itself with its plans' bodies read, and the rest not lapped.

## What was built

- **The edge's tiles are walked, not the city's** (`ResistanceDirector._edge_tiles_a_mast_may_stand_on()`): the
  tiles of `_circle_edge` that are sidewalk or square, sidewalks first and each row by row, which is the order
  `CityMap.tiles_of_type()` lists them in, so the feet offered are the ones the walk of the city found, in its order.
- **The door points are made at the dawn of the day whose task puts a mast up near the mark**
  (`_doors_a_mast_keeps_clear_of()`, asked in `_ask_ahead_for_the_task_ground()`) and kept with the map
  `setup()` was handed; `_add_a_mast_near()` hands them to `MastSites.is_eligible()`.
- **The walk's plans are read ahead at the same dawn ask** (`EventsAhead.prepare_her_route_for()`,
  `WalkSiting.read_the_walk_ahead()`, `LocationGround.read_ahead()`, `StreetInvalidation.read_ahead()`,
  `StreetRule.read_ahead()`): `OneSidewalkOpenRule` keeps a reading of each plan by the plan's version
  (`EventPlan.line_version()`), made the first time the rule meets the plan, and the dawn makes it for the
  day's plans, so the touch reads only the plans drawn since. The siting's lay-out of the mast (the `lay_among()`
  call, two runs each, a temporary environment variable switching the read-ahead off) is 6.2 and 6.1 ms without it
  and 5.2 and 4.3 with it on seed 4242, 4.4 and 4.6 without and 3.2 and 3.2 with it on seed 67: about a millisecond.
  A rule that keeps no reading by plan does nothing (`StreetRule.read_ahead()`), and a fake siting counts
  the asks (`FakeWalkSiting.walk_reads`).
- **#1906's two review notes.** `DayReach.flood_ahead()` asks `spent` before it begins a flood as well as between
  its steps, so a frame with no time left begins none; and the doc of `keep_flooded_ahead()` says the
  flag stays said once the task is placed (a later draw that shuts ground has the reach flooded ahead again, in
  time nothing waits on). `tests/test_day_reach.gd` gains a random test of a draw meeting a flood under way: on the long street (a map whose flood takes many steps; the city map's one step finishes it), 12 seeds draw a body far down the street, leave its flood a step or two in, draw a second within what the flood has reached, and ask nothing between (a question finishes the flood under way). With `shut_more()`'s drop of the flood under way taken out, the test fails (790 of 4128 answers differ, run here); an earlier version that asked after every round passed with the drop removed and was wrong, and the test counts the draws that meet a flood the grid double began and that is not yet done (`CountingGrid.has_a_flood_under_way()`), failing when none does: with `ReachabilityFlood.KEYS_A_STEP` made huge, so every flood finishes in one step, it fails on that guard (0 times), with the drop or without. The file's older random rounds ask after every round and have no draw that meets a flood under way.

## Placement is main's

`tests/probes/director_placement_fingerprint.gd` prints the same 2359 `DP` lines on main (`f558e52ed`) and on the
change, and `tests/probes/cordon_placement_fingerprint.gd` the same 21609 `CP` lines. The run log's `contact`, `roll` and
`ahead` lines of a `--route` walk (the lines that say a draw was stale or ready left out, since they
depend on the clock) are equal on both trees on day 11 of seeds 12345, 4242 and 67 (16 to 20 lines a walk, two walks of
each tree), "a mast is generated at (85,107) for the task, 547px from the mark" among them on seed 4242.

## Frames

Headless `--route mark,task,calm,home --invincible --no-title --frame-record --no-save`, the walk's own length, main
(`f558e52ed`) against the change in alternation, the order swapped in the second round; `tools/machine-quiet.py` before and
after every run (load per core, its bar 0.25; most runs were on a busy machine, 0.21 to 0.43, and are read for their size).
The touch's `resistance` bucket and the frame it is in without the walker's own planning (`rig`, zero in play), ms,
first round / second:

| walk | tree | touch, `resistance` | frame without the rig | load per core, before-after |
|---|---|---|---|---|
| 4242/d11 | main | 20.6 / 16.8 | 28.7 / 24.4 | 0.43-0.29 / 0.28-0.27 |
| 4242/d11 | change | 9.1 / 7.0 | 17.4 / 14.1 | 0.29-0.21 / 0.29-0.28 |
| 67/d11 | main | 29.4 / 37.2 | 36.3 / 44.8 | 0.21-0.25 / 0.35-0.26 |
| 67/d11 | change | 10.0 / 7.1 | 18.1 / 12.7 | 0.25-0.25 / 0.27-0.33 |
| 12345/d11 (no mast put up) | main | 2.9 / 2.6 | 10.1 / 9.0 | 0.25-0.27 / 0.27-0.23 |
| 12345/d11 | change | 2.6 / 2.6 | 8.9 / 9.0 | 0.26-0.29 / 0.26-0.27 |

Reading, said plainly:

- **The touch falls by 10 to 30 ms** (seed 4242 from 17 to 21 ms to 7 to 9, seed 67 from 29 to 37 to 7 to 10), and the frame
  the player sees at it from 24 to 45 ms to 13 to 18: the second round of each seed is under the 16.7 ms line, the first
  round of each is 17 to 18 ms. The line is not held at every touch.
- **One frame is not explained**: the change's first walk of seed 4242 has a 13.9 ms `resistance` frame 4.2 s in
  (a 49 ms frame with the walker's planning), where neither of main's walks nor the change's second has one.
  Nothing the change adds runs there that is not in the dawn's ask; it came once.
- **A day with no mast to put up is level** (12345, 2.6 to 2.9 ms on both trees), and `frame_without_rig_p99_ms` is 9.5 to
  9.7 on both trees on every seed.

## What is left in the touch

Seed 4242's touch of 7 to 9 ms on the change is `_add_a_mast_near()` 5.9 ms (the scan 0.7, the siting 5.2: about 2 ms of
it `room_around()`'s gap to every placed plan, 350 of them, for the one candidate that passes, the rest not lapped), her paths to
the edge of the circle 2.1 ms (`_follow_the_paths_to_the_edge()`, which every touch holds) and the
rest. The item `place-the-task-in-pieces.md` holds it.

## Not built

- **`room_around()` asked only of the plans near the candidate** (the box prefilter `NearbyPlans` makes for the
  director's sweeps, exact for a gap shorter than a reach). It is the next 2 ms of the siting and a change to the
  rule every placement of every day asks, which this change does not need to reach the line; filed in the item.
- **The mast's siting made at the dawn.** The siting's answer depends on the plans the day has drawn by the touch (each unit
  she meets draws more), so an answer made ahead is not the touch's; only what does not depend on them is done ahead
  (the plans' readings, which the touch finds current by their versions).
- **The edge's tiles kept from the dawn.** The circle is round where she read the mark, which the dawn does not know.

## Picks, open to the player's overturn

The player's words ask that the game be sorted out of its lag (speckled-elk #1811) and name neither the scan nor its
cure. Built on the builder's pick, named in the pull request:

- **The read-ahead rides on the dawn ask that prepares a rigged row** (`prepare_her_route_for()`), not on an
  `EventManager` call of its own: `EventManager` is another live agent's file this change leaves alone, and the siting
  that lays a rigged row judges it among the same plans.
- **The door points are kept by the director for its map**, since `MastSites` is static and its callers ask it of one
  tile at a time.
