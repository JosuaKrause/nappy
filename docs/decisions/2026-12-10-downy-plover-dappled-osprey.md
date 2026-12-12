# downy-plover — The city-guarantee gaps: four tests, and a back edge no input can see · 2026-12-11

The test audit found five breakages of the code that keeps every day winnable that the whole suite let through (1,678,202 checks, 0 failures each). Four are now held by a test in the suite of the module it tests, each shown to fail with the breakage applied and pass without it; the fifth is not a gap.

**Built.**
- `tests/test_street_network.gd` (new): `StreetNetwork.route_count()` on the real lattice with every street closed but the few a case opens. A closed street carries no route (a chain with any one link closed counts none; a second route through a closed street is not a second route), and the count stops at its cap (cap 0 counts none, cap 1 counts one although two routes are open). The first is the audit's "closed streets still counted", which the one-archway case in `test_routes_lattice` masks because the access loop skips a closed access street anyway; the second is its off-by-one on the cap.
- `tests/test_closure_planner.gd` (new): `ClosurePlanner.calm_to_shut()` on a hand-drawn strip with a park on each of three blocks, which blocks are calm being the one answer a `CityMap` subclass gives. The floor is written as the literal two, not as `MIN_CALM_AREAS_REACHABLE`, since every other reader of the constant moves with it: two areas leave one open when one is shut, three reachable areas let one be shut (the control), three with one walled in leave one reachable, and of two used areas out of three only the first is shut.
- `tests/test_city_map_blocked_segments.gd` (new): `CityMap.blocked_segments()` on a hand-built map with one absent street, with and without closures handed in, and that the answer is a copy.

**Fail without, pass with** (the five mutations of the audit, applied to `src/`, the three suites run, reverted):
- closed streets keep capacity: 7 failures, in `test_street_network`.
- cap `found < cap` to `<=`: 2 failures, in `test_street_network`.
- `MIN_CALM_AREAS_REACHABLE` 2 to 1: 3 failures, in `test_closure_planner`.
- `closed_today` dropped from `blocked_segments()`: 1 failure, in `test_city_map_blocked_segments`.
- residual back edge removed: 0 failures, and no test can give one (below).
Without a mutation the three suites pass with every check.

**The residual back edge is equivalent, and has no test.** The audit read it as a real gap in the function's contract. It is not one: each street already carries one unit in each direction, so after a unit runs u to v the reverse direction has two, which is what lets the second augmentation undo the first; the `+ 1` on the reverse edge only adds capacity to an edge the path just used, which a later augmentation could use again, and the doorstep has two exits (a unit each), so the flow is never more than two augmentations long and a third never runs. A random search found no input where the two differ: a Python replica of the algorithm, run with the back edge and without, over 4x4 junction lattices (about 700,000 random open sets, caps 2 and 3) and 8x8 (60,000 sets at four densities, one to eight access streets), agreed on every one, and 84,584 of the counts reached two. A test that holds it would pass with the code deleted, which **writing-tests** says holds nothing. The doc on `route_count` says that the count is a max flow; the test suite's header says why the back edge has no case.

**Not tested**, because the audit's reading did not make it a player-visible guarantee: the cap with a value over two (every caller passes one or two, and a cap over two returns two whichever way it is written).

**What the planner test does not hold.** `_invariant_holds` and the closure planner's `plan_day` use the same constant on a generated city and a route tree; `calm_to_shut` is the public entry that states the floor, and the lowered constant fails its two sites there (the count of open areas, and the count reached after the shutting). The `plan_day` site is held by the routes closures suites, which read the constant and so follow it.

**The cost row of the map suite is its own, 21 ms**: the first `CityMap` a process builds costs about 1.2 s and is charged to whichever suite runs first (alphabetically this one), so a run of it alone or first reads 1.2 s; behind another map suite it reads 21 ms. The table plans shards from a suite's own cost, and the warm-up falls on one suite per process whatever the plan.

**Choices the audit left open** (the builder's, open to overturn): the planner test uses a real `CityMap` with a hand-drawn tile grid and a subclass answering `calm_blocks_now()` rather than a fake with no tiles, since `calm_to_shut` sweeps the grid it is handed (`walk_field`, `reaches`), the same hand-drawn shape `test_city_map_calm_reach` uses; the street-network suite uses the real lattice because `StreetNetwork` has no state but the lattice and every network is the same.
