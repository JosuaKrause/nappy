# Where the time of the fifteen heaviest suites goes · 2026-12-15

The numbers behind the first item of tawny-heron, the game's tests take half as long again as five weeks ago. `data/` holds the counts per suite (`summary2.txt`), CI's two tables, the bisections and, in `data/dawn/`, what the dawn's probe printed in its three rounds on each commit (`dawn-summary.txt` sums them), `cordon_a_detail.log`, the cordon suite's own counts, and in `data/probes/` the probes and the patch that counts. The logs of the first pass and of each suite (`data/runs/`) are not kept.

**Running it again.** A probe is copied to `tests/probes/` of a checkout of the commit it is for and run as a suite is, `godot --headless --path . res://tests/tests.tscn -- probes/<file>.gd`: `dawn_time_new.gd` on today's, `dawn_time_old.gd` on the old one, in turns. For the counts, `instrumentation-today.patch` is applied on today's commit (`git apply`), with `zz_probe.gd` copied to `src/`, and one suite is run by its name. `cordon_a_detail.log` came from one more counter, round `CordonInTheWorld.tapes()`, `officers()` and `is_across_tape()`, which the patch does not hold. The bisection runs `bisect_probe.gd` twice on each commit of `git rev-list --first-parent` between the two, takes the smaller, and halves at 300 ms for the routes and 330 ms for the city. Today is `main` at 9a5ec24776ecaadc59cf0a3f5b4f9ad88d5ffb0b; 2026-11-10 is `main` at 651606332efa4e2754e0f560e3e2c0d9c4f02c49.

## Method

- **Machine**: 24 cores, 1-minute load about 2 to 3 throughout (other agents' Godot runs); every
  run is one Godot process, one suite at a time, started directly
  (`godot --headless --path . res://tests/tests.tscn -- test_<x>.gd`), timed with `/usr/bin/time`.
  Wall and CPU (user+sys) are within 1 s of each other except `test_main` (see below), so load did not
  move the times; the loadavg before and after each run is in the logs.
- **Counting** is from outside: wrappers (never committed, `data/probes/instrumentation-*.patch`) around
  `CityGenerator.generate`, `City.build`/`start_day`, `RunCity.build`, `RouteTree.for_day`,
  `ClosurePlanner.plan_day`, `SealPlanner.plan_day`, `RegionPlanner.plan_day`, `MastSites.compute`,
  `EventScheduler.build_day`, `DayPlanner.plan`, `GameDawn.planned`/`draw_every_unit`, `Crowd.step`,
  `EventInstance.step` and the cordon sweep's step helpers, and the runner's frame counters. Each call is
  keyed by what it is asked (city seed, day, the stream's seed and state, plus a fingerprint of the map's
  shut calm areas, fenced park and absent streets). **"Twice" means the same key**: it is the same
  inputs by that key, not proven to be the same output. Times are inclusive; nested calls are inside
  their callers (a tree grown inside `City.start_day` is in both lines).
- **Two full passes** of the fifteen (runs1 with coarser keys, runs2 with the fingerprint) agree within
  5 % per suite (largest: `test_seals` 247 vs 258 s), so no conclusion rests on one run. The instrumentation
  itself costs about 3 % (`test_scheduler_mouse_piles` 123 s instrumented, 119 s clean).
- CI's seconds are the `plan` job's tables (runs 49612815447 and 42903440189); the local seconds are 0.8 to 1.1 of CI's, by the
  suite (`test_spent_park` 0.87, `test_regions` 1.0, `test_park_cordon_seeds_a` 1.09), so a saving named here is not CI's to the second.

## 1. The fifteen (local seconds, run 2; the two runs' CPU seconds differ by under 1 s from wall unless noted)

| suite | CI now / 11-10 | local wall (CPU) | cities laid (calls / distinct seeds / repeats; s) | day trees grown (calls / distinct / repeats; s, of which repeats) | dawns planned (calls / repeats) | stepped and waited for | where the rest goes |
|---|---|---|---|---|---|---|---|
| spent_park | 319 / 127 | 276 (275) | 50 / 41 / 9; 18.0 | 504 / 374 / 130; 188.8 (54.2) | 43 whole-day plans (`GameDawn`, every unit drawn) / 0; 22.0 | 1 tick wait, 4 frames | closures 74 calls 8.3 s; 38 s other suite code |
| seals | 268 / 106 | 249 to 260 | 42 / 24 / 18; 15.5 (6.7) | 270 / 113 / 157; 128.6 (74.9) | 24 / 0; 15.1 | none | seals planner 438 calls / 273 repeats, 28.2 s (19.8 repeated); closures 168 / 55 repeats 16.8 s |
| events_scheduler | 246 / 145 | 199 to 211 | 27 / 14 / 13; 9.8 (4.7) | 172 / 71 / 101; 90.9 (55.0) | 167 / 94; 185.8 (the tree and the unit draw included) | none | draw of every unit 85.0 s (47.4 repeated); `build_day` 17.5 (10.6) |
| tutorial_dog_walkers | 213 / (new) | 193 to 196 | 72 / 24 / 48; 26.9 (18.2) | 72 / 24 / 48; 34.4 (23.2) | 72 / 48; 24.2 (16.2) | 31,722 walk ticks (`step_what_is_ahead` 44.6 s, `step_the_encounters` 18.1 s), 1.6 M instance steps 11.7 s; no frames | `City.start_day` 51.9 s (35.0 repeated), `RunCity.build` 9.2 s; 3 paces x 24 seeds, each pace lays the city again |
| regions | 202 / 62 | 201 to 204 | 11 / 11 / 0; 3.9 | 340 / 114 / 226; 153.8 (102.8) | 8 / 4; 4.1 | none | 12 cases each grow the tree and region plan of the same seeds and days; closures 102 calls 10.8 s (4.5 repeated); seals 132 / 60, 6.3 s |
| routes_fallen_trees | 188 / 67 | 169 | 12 / 12 / 0; 4.5 | 280 / 168 / 112; 128.5 (50.7) | 0 | none | closures 280 calls / 112 repeats, 30.1 s (12.0); regions 1.3 s |
| resistance_neighbor_walks | 165 / (new) | 159 | 40 / 40 / 0; 14.2 | 75 / 63 / 12; 34.8 (5.6) | 75 / 12; 16.5 | 37 k instance steps 0.8 s | `City.start_day` 59.6 s (9.4 repeated), `RunCity.build` 9.9 s (78 builds on 40 seeds); about 57 s not named (his walks, the unit draw round her door) |
| scheduler_mouse_piles | 154 / (new) | 123 | 12 / 12 / 0; 4.2 | 96 / 12 / 84; 51.1 (44.7) | 96 / 0; 114.8 | none | whole-day unit draw 54.3 s (96 times, each roll differs); `build_day` 7.6; masts 96 calls / 84 repeats 1.8 s |
| routes_closures_c | 148 / 62 | 121 to 123 | 6 / 6 / 0; 2.3 | 180 / 90 / 90; 80.2 (40.5) | 0 | none | closures 156 calls 15.7 s (0.5 repeated); about 20 s other rig code |
| events_placement | 145 / 102 | 140 | 11 / 10 / 1; 3.9 | 131 / 56 / 75; 70.9 (42.0) | 64 / 16; 47.8 (unit draw 33.1) | none | seals 26 / 10, 1.4 s; about 21 s other |
| main | 136 / 30 | 128 wall, 95 CPU | 10 / 10 / 0; 3.7 | 29 / 14 / 15; 14.7 (7.0) | 32 / 17; 10.1 | 7,051 process frames, 2,061 physics frames; `pass_ticks` 270 ticks 6.7 s | `City.start_day` 21.5 s (10.6 repeated); **34 s of the wall is idle**: waits on physics frames at the engine's real 30 Hz (`wait_out_her_door`, `wait_out_the_loss_beat`, `until_booted`), plus two `OS.delay_msec(250)` |
| park_cordon_seeds_a | 116 / 134 | 124 to 127 | 14 / 14 / 0; 5.1 | 14 / 14 / 0; 5.9 | 14 / 0; 1.9 | 110,850 hand-stepped cordon ticks (`ParkCordon.tick` 8.8 s); 56 tick waits 1.7 s, 55 frames | **about 68 s of the 126 is the sweep's own bookkeeping**, per tick: `CordonInTheWorld.tapes()` 178 k scans 45 s, `officers()` 113 k scans 23 s (see proposal 9); `City.start_day` 10.9 s |
| park_cordon_seeds_c | 114 / 100 | 121 to 123 | the same shape as a (14 cities) | 14 / 14 / 0; 6.0 | 14 / 0 | 111,285 cordon ticks | the same as a |
| routes_closures_a | 104 / 46 | 82 | 6 / 6 / 0; 2.3 | 109 / 84 / 25; 50.9 (12.3) | 0 | none | closures 108 / 24 repeats 11.5 s |
| crowd_field | 100 / 46 | 89 | 2 / 1 / 1; 0.7 | 1 | 1 / 0 | 17,890 `Crowd.step` 56.6 s, 45 crowd day starts 1.1 s; 8 tick waits, 86 frames | no repeats worth naming; about 30 s other rig code (counting agents in view) |

Reading the table:

- **The one thing that dominates is `RouteTree.for_day`**: 2,287 trees grown across these fifteen,
  about 0.45 s each in a suite, 1,040 s of the fifteen's roughly 2,400 local seconds, and 513 s of that is the same tree grown again
  (same city seed, day and map state) within one suite. Cities laid is the smaller term: 33 s of
  repeats over all fifteen.
- **Where one suite's checks share nothing though they ask about the same cities**:
  `test_regions` (twelve `_test_*` cases each grow the tree and region plan of the same seeds and
  days; 226 of 340 trees are repeats, 102.8 s), `test_seals` (270 trees for 113 distinct, and
  the planner asked 438 times for 165 distinct plans), `test_scheduler_mouse_piles` (eight rolls
  per city each grow the tree and the mast sites of the same city and day: 84 of 96 trees, 44.7 s),
  `test_routes_closures_a`/`_c` (`_plan_uncached()` grows a tree the rig's own `_todays_tree()` cache
  already holds), `test_routes_fallen_trees` (`_plan()` and the fallen-tree case grow the same 112
  trees), `test_events_scheduler` and `test_events_placement` (`GameDawn.planned()` grows the day's
  tree on every dawn it plans), `test_tutorial_dog_walkers` (three paces lay and start every seed's
  city three times) and `test_spent_park` (130 repeated trees).
- **Frames waited for are not the cost** in thirteen of the fifteen (none, or under 2 s). The two
  exceptions: `test_main` (34 s idle on real-time physics frames, above) and the cordon suites'
  hand-stepped ticks (not frames at all).
- `park_cordon_seeds_b` was not in the fifteen and was not run; it has the same shape as a and c.

## 2. The game itself: laying a city and planning a day (same 10 seeds 90210 + 31 i, days 1, 2, 5, 9, 14)

Three alternating rounds (new, old, new, old, ...) of one probe each (`data/probes/dawn_time_new.gd`, `dawn_time_old.gd`),
the old tree being `651606332` (2026-11-10, the commit of CI run 42903440189). Each stage is the game's own
(`DayPlanner._plan_a_day()` order); values are the mean over the 10 seeds (x 5 days), the three rounds
in order; the rounds agree within 4 %.

| stage | 2026-11-10 | today (9a5ec2477) | change |
|---|---|---|---|
| `CityGenerator.generate`, one city (one attempt every seed in both trees) | 298, 295, 305 ms | 362, 349, 362 ms | **+21 %** |
| mast sites, per city | 16.6 ms | 20.4 ms | +23 % |
| repaint for the day | 3.6 ms | 4.3 ms | +20 % |
| `RouteTree.for_day` | 155, 151, 158 ms | **464, 448, 459 ms** | **x3.0** (day 1 485, day 2 515, day 5 517, day 9 415, day 14 389 ms today; 144 to 166 on every day then) |
| region plan | 4.6 ms | 4.2 ms | none |
| closures | 179, 172, 183 ms | 178, 170, 176 ms | none |
| seals | 22.1, 22.0, 23.2 ms | **53.4, 51.9, 54.4 ms** | **x2.4** |
| `EventScheduler.build_day` | 1,145, 1,110, 1,169 ms (every unit drawn) | 110, 106, 110 ms (units draw as she nears them) | -90 % |
| drawing every unit of the day (tests only, not the game) | n/a | 518, 510, 533 ms | |

**The dawn as a whole did not get slower**: the stages of a day (mast sites to `build_day`, without laying the city and without
drawing every unit) sum to about 1,520 ms then and about 820 ms today. Nearly all of the gain is `build_day`, which fell by a second
because the units are drawn as she nears them: that drawing, 518 ms for every unit of a day, is moved into her walk and not gone. **Three parts did get slower by more than a fifth, and she waits for each at the dawn**:

1. **The day's route tree, +300 ms every dawn (x3.0).** Bisected over the 833 first-parent commits between
   (one measurement = two runs of `data/probes/bisect_probe.gd`, threshold 300 ms; `data/bisect_tree.log`):
   last good `e7c926402` (tree 159 ms), first bad **`6c6f90fbf`, "A route to a park ends at the park's
   junction with one cell touching it, and stays off the park's streets" (#1965, inbox #1950 part B, R1)**
   (tree 401 ms). What it does there: `RouteTree` bars every probe to a park from the park's ground, edge, streets and
   the boxes of its junctions (except the one it steps into), and "nodes that cannot reach home under those bars are
   neither starts nor steps" (`AreaBars.reach`), so each park's growth floods the lattice again under that park's bars
   before it grows; a merge's chain is checked clear of the park too. About 70 ms more come after it (432 ms at
   `cf0002964`, 474 at `cec601234`, commits where the bisection landed and not causes). The change between them that touches the
   routes is `29675fabf`, "No route crosses or runs beside another open park" (#1968), which adds the bars of every other open park: its likely owner, not measured.
2. **The seals, +31 ms (x2.4).** Not bisected separately. The likely cause is the same commit `6c6f90fbf`: the record tiny-toad counts the
   seals on open parks' streets before and after it, 5,392 and 10,657 over 26 seeds and 14 days, so about twice as many are placed.
   The time for one seal is not measured.
3. **Laying a city, +60 ms (+21 %).** Bisected the same way (`data/bisect_gen.log`, threshold 330 ms): the
   largest step is **`01586ac73`, "Every city lays the second day's tutorial ground: a second park two blocks from
   day 1's" (#1987)**, 326 to 371 ms (+45 ms), after a +12 ms step at `6c6f90fbf` and about +20 ms spread over
   the commits between `e7c926402` and `8cc8d6fdf`. The city's size is unchanged (5120 x 5120 px at both ends).

The tree and the seals are the cause of most of the suites' growth (section 1): the tree's +0.3 s on each of
2,287 tree-growing calls is about 690 CPU seconds in these fifteen alone, the repeated trees among them.

## 3. What could be shared or left out without holding less

Seconds are local CPU from the counts above; CI's differ by the suite (the method). "Validated" means I made
the change in my checkout and ran the suite: **same check count, 0 failures** and, for the mouse suite, the
same printed mouse counts (478 mice, 441 near a pile). None was committed. No proposal drops a seed, a day, a
check or a city.

| rank | suite | proposal | saves | risk |
|---|---|---|---|---|
| 1 | test_regions | the twelve cases take the tree and region plan of a (seed, day) from one cache in the suite (as `routes_closures_rig.gd` does with `_todays_tree()`), instead of each growing their own | about 100 s of 201 (226 repeated trees; not validated) | the cases mutate the map (`close_streets`, repaint per day); the tree does not read closures (`RouteTree._for()` reads `blocked_segments()` with no closures), but a case that repaints to a different day between uses must key on the day, as the rig does |
| 2 | test_seals | the suite grows 270 trees for 113 distinct, its `run()` and each `_test_*` case their own; one cache per (seed, day, tutorial route) | about 75 s of 249 (not validated); the planner's own repeats (273 of 438 calls, 19.8 s) are the determinism checks where two plans are the point, so they stay | the tutorial route is part of the tree's inputs on days 1 and 2 (the suite holds it): key on it |
| 3 | test_events_scheduler | `GameDawn.of(...).on(tree)` with one tree per (seed, day), 94 of 167 dawns repeat the same city, day and stream | about 55 s of 199 for the tree alone; planning the same dawn twice is a further 45 s (unit draw 47 s repeated) but only where two cases read the same plan (not checked case by case) | the plan objects are mutated by what stands them (`stand_as_a_seal()`); share only the tree and the mast sites |
| 4 | test_spent_park | one tree per (seed, day, spent areas) | about 54 s of 276 (130 repeats; not validated) | the key must include the used areas the suite varies on purpose (the fingerprint above does) |
| 5 | test_routes_fallen_trees | `_plan()` and `_test_a_fallen_tree_only_falls_where_a_tree_stood` grow the same 112 trees: one cache | about 51 s of 169 (not validated); the suite's header says it re-plans a seed's fourteen days uncached on purpose: the closures stay uncached, only the tree is shared | low if the planner stays uncached |
| 6 | test_scheduler_mouse_piles | one tree and one mast list per city, `.on(tree).masts(sites)` on the eight rolls | **validated: 119 s to 74 s (-45.6 s)** | low: same outputs |
| 7 | test_events_placement | the same as 3: 75 repeated trees | about 42 s of 140 (not validated) | as 3 |
| 8 | test_routes_closures_c (and a) | `_plan_uncached()` takes `_todays_tree(map, day)` instead of growing its own | **validated: c 121 s to 78 s (-42 s), a 81 s to 65 s (-16 s)**; `_b` is the same rig, not run | low: the determinism case still plans the closures twice, uncached |
| 9 | park_cordon_seeds a, b, c | `CordonInTheWorld.tapes(city)` is scanned twice a tick in the busker walk (the loop and `is_across_tape()`); once, and `ends()` of each tape once a tick | about 22 s of a (178 k scans, 45 s, half of them the second); c has a's shape, and b was not run; not validated | low: nothing changes between the two reads |
| 10 | tutorial_dog_walkers | the three paces of a seed share the generated city's data and the day's tree and closures; each pace still starts its own `City` | about 45 s of 193 (city 18.2 s, tree 23.2, closures 4.3); not validated | a walk mutates the map; use `CityMap`'s own copy (`twin()`) and a cache by seed, never the walked instance |
| 11 | test_seals, spent_park, events_scheduler, dog_walkers | the 18, 9, 13 and 48 repeated `CityGenerator.generate` calls of the same seed: generate once per suite per seed and hand out copies | 6.7 + 3.3 + 4.7 + 18.2 = 33 s (not validated) | the same as 10 |
| 12 | resistance_neighbor_walks, main | repeated `City.start_day` (12 and 17 repeats) and the 38 repeated builds | about 10 s each; not validated | the cases walk the city, so the instance is not shared; lower value |

The biggest lever is not a test change: **making `RouteTree.for_day` cheaper in the game** (section 2)
takes up to 690 s out of these fifteen suites, if a tree takes 155 ms again, and 0.3 s out of every dawn, holding exactly as much; the repeats are in those 690, so the two savings overlap. That is a
game change the player would see only as a faster dawn, and is outside "take out the repeats".

Sharing alone, taken together (1 to 8 each counted once, their tree repeats only): about 513 s of the
fifteen's tree repeats, of about 2,400 local seconds, plus the cordon bookkeeping (about 66 s over a, b, c if b
is like a and c), plus 33 s of city repeats: roughly 550 to 600 s, a quarter of these fifteen, none of it holding less.

## What I did not measure

- The other 395 suites, `park_cordon_seeds_b`, and the legs' real critical path in CI (the plan's shard split, queueing, the account's
  concurrency).
- **Whether a repeated key is a repeat of the same output.** The key is the inputs (seed, day, stream, map's
  shut calm, fenced park and absent streets); a case that changes something else about the map between two
  identical keys would make a "repeat" a different computation. I checked this only where I changed the code
  (proposals 6 and 8: identical results) and not for 1 to 5, 7, 9 to 12.
- Time not named: spent_park 38 s, seals about 50 s, neighbor_walks about 57 s, events_placement 21 s, crowd_field about 30 s, closures_c about 20 s are
  the suites' own code (counting, asking, scanning), not attributed function by function. The cordon suites' bookkeeping
  was broken down only in `park_cordon_seeds_a` (`data/runs/cordon_a_detail.log`); c is the same shape.
- The game's dawn was measured as its stages in the order `DayPlanner._plan_a_day()` runs them, without the
  run, the `City` node, the crowd's start or the draws as she walks; the dawn the player waits for also includes
  `City.start_day` (repaint, ground, dressing), which I timed only inside the suites (0.8 s on one city in `crowd_field`, about 0.7 s
  in `spent_park`), not against 2026-11-10.
- Seals' slowdown was bisected to a likely commit by reading its diff, not by timing the planner across commits.
- CPU time is the process's (user+sys) from `/usr/bin/time`; per-stage times are wall clock inside the process
  (the process is single threaded, wall and CPU agree to 1 s per run).
- Before the second pass the first (runs1) was keyed by seed and day only and over-counted repeats in suites that
  vary used areas (spent_park showed 317 repeated trees, the fingerprinted pass 130); the table uses the second.
