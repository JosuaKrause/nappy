# Take out the repeats without holding less

What a suite works out twice is worked out once. The seeds, the checks and the number of cities looked at stay as they are, so no sweep gets smaller. Each change is seen to fail on a defect the check failed on before it, and the suite prints the same counts.

Ranked by the seconds they save, from section 3 of `docs/evidence/tawny-heron-suite-time-2026-12-15/README.md`, which has the risk of each:

- `test_regions`, about 100 s: one tree and region plan for a seed and a day, shared by its twelve cases.
- `test_seals`, about 75 s: one tree for a seed, a day and the tutorial's route. The planner asked twice for the same seals is the check that it answers the same, and stays.
- `test_events_scheduler` (55 s) and `test_events_placement` (42 s): one tree and one list of mast places for a seed and a day, handed to the dawns planned on it. The plans themselves are not shared, since standing a thing changes its plan.
- `test_spent_park`, about 54 s: one tree for a seed, a day and the parks used up.
- `test_routes_fallen_trees`, about 51 s: the tree alone is shared; the closures are planned anew each time, which is what the suite is for.
- `test_scheduler_mouse_piles`, 45 s, tried and the same 478 mice: one tree and one list of mast places for the eight rolls of a city.
- `test_tutorial_dog_walkers`, about 45 s: the three paces of a seed share the laid city's data and the day's routes, each with a copy of the map, since a walk changes it.
- `test_routes_closures_c` (42 s) and `_a` (16 s), tried and the same counts, and `_b` with the same rig: the uncached plan takes the rig's tree.
- `test_park_cordon_seeds_a`, about 22 s: the tapes are looked for once a tick and not twice. `_c` has the same shape, and `_b` was not timed.

**What may share a tree.** `RouteTree.for_day()` grows from the map, the day and the tutorial's route, and the tree keeps that map and asks it again later (which tiles are shut, the street network). So a tree is shared only between cases that use the same map object, with the same parks shut or used up, the same fenced park and the same streets missing. `test_regions` closes streets on its maps and `test_spent_park` uses parks up, so there each state has a tree of its own. One pull request for each rig that gets the shared tree.
