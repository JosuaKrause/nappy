# golden-sparrow — Day 1 walks the route the city was laid round: the search, the redraw and the save's city seed go · 2026-11-29

**Asked** (inbox #1838, #1841 in 2026-11-29-merry-wombat): lay a tutorial park and a one-bend route first and keep lasting barriers off it, and teach finding a park with cues that exist every day. The first record of the entry (golden-sparrow) lays the ground, `TutorialGround`. This is the second item: day 1 walks that route and nothing else, and everything that existed to cope with a city that held none goes.

**Built.**

- `TutorialRoute.on(map)` is the only way a route is made. It reads the doorstep's street, the five lesson streets, the six junctions and the park off `map.tutorial_ground()` and needs no catalogue. It answers null for a map with no ground (an authored scene's recipe city) and where the ground does not stand on the map (a lesson street gone, as the escape's cut leaves it). `TutorialRoute.for_city()`, its `_Chooser` and the refusal table they carried are deleted: the layout and the generator's second opinion (`CityGenerator.validation_problems()`, `TutorialRoute.reaches_a_second_area()`) answer each refusal. `TutorialRoute.is_a_precinct()` stays, since the ordinary seals read it too.
- The redraw is gone: `TutorialCities` and `tests/test_tutorial_cities.gd` are deleted. `Main._the_run_city()` is the authored map if the flow has one, else the city of the run's seed from the boot's map source, and `_build_the_city()` reads the route with `TutorialRoute.on()`. `RunFacts.city_seed()`, its setter, its save key and the three branches of `_the_run_city()` that read it are deleted: the city is a function of the run's seed alone again. `GameSave.FORMAT_VERSION` is already 2 from the first item, so no further bump.
- `SealPlanner`'s day-1 case for a precinct side street (the burst water main across its mouth, `TUTORIAL_PRECINCT_SEAL_ID`) is deleted with its test branch. `tools/dead_code.py` finds `SealPlanner.tutorial_mouth_stub()` read by tests alone once the search is gone, so it is deleted too, and `tests/test_seals.gd`'s flood allows the route's `kept_ground()` (each side street's half nearest the route) in its place. Nothing reaches the precinct case: over seeds 1 to 400 and 166299 the laid routes have 4411 side-street mouths and none is on a precinct (`tests/probes/golden_sparrow_route_laid.gd`).
- The opening shot plays in every fresh run: `Main._the_opening_shot_route()` is never null on a generated city. `tests/test_main.gd`'s shot case boots seed 166299 (a city the search found no route on) without asking the run's facts for a city seed.
- Deleted probes whose subject was the search: `fluffy_plover_no_route`, `grassy_beaver_tutorial_routes`, `tutorial_ground_laid` and `tutorial_ground_cities`. The probes that remain read `TutorialRoute.on()`.

**Measured first: the lessons on the laid layout** (`tests/probes/grassy_beaver_lessons.gd`, day 1 planned as `DayPlanner` plans it, the 144 seeds of the city suites and 1 to 120): the market stall stands on 143, the delivery van on 144 and the yeller on 121. The searched route the game played before stood them on 142, 138 and 117. The yeller stands, so the risk the item names (no yeller on any seed) does not come true. His 23 misses are all `UnusedCalmRule`: his 223px field reaches the tutorial park, a calm area she has not used, from every tile of his slot; the stall's one miss is `RouteLineRule`. On every one of the 121 his beat reaches lesson (5)'s junction box, so the open choice of the record grassy-beaver-golden-puffin (lessons (5) and (6) on one spot) is unchanged.

**The split table**, each shape laid by a throwaway variant of `TutorialGround` (the first run's length and the park inside the elbow or across the last street) over the same 144 seeds, stall / van / yeller standing, and the share of north and south bends:

| Shape (first run / second run) | Park | Stall | Van | Yeller | North / south |
|---|---|---|---|---|---|
| 3 / 2, the layout | inside the elbow | 143 | 144 | 121 | 70 / 74 |
| 3 / 2 | across the last street | 141 | 143 | 129 | 70 / 74 |
| 2 / 3 | inside | 141 | 141 | 141 | 0 / 144 (see below) |
| 2 / 3 | across | 143 | 141 | 132 | 69 / 75 |
| 1 / 4 | inside | 142 | 144 | 137 | 70 / 74 |
| 1 / 4 | across | 142 | 144 | 133 | 71 / 73 |
| 4 / 1 | inside | 138 | 143 | 0 | 70 / 74 |
| 4 / 1 | across | not measured: the generator found no legal city for a seed in minutes, 45 of 144 seeds in the probe's 900 s | | | |

The 2 / 3 inside row has no north shape: its northern park lies two blocks from home, which the generator refuses, so every seed that draws north walks on to another seed and the sample repeats the same southern cities. Its 141 each is over those repeats and is not comparable. With 4 / 1 the park lies along the yeller's street, so `UnusedCalmRule` refuses him on all 144.

**The layout stands, and one shape holds more lessons.** The item says the layout stands unless another shape holds more lessons, and 1 / 4 with the park inside the elbow holds 423 (the yeller on 137) against the layout's 408 (the yeller on 121). The design's other reasons for 3 / 2 are not measurable here (the bend one street from her door, with four of the five lesson streets running along the screen's short side, against the longer run along the screen's long side), and a different shape changes every seed's city again, so it is left to the orchestrator and the player, who play it (see the report's fork). Nothing in this item depends on the choice but the numbers above.

**Measured after** (seeds 1 to 400 and 166299 for the route, the 144 for the rest):

- A route on 401 of 401 cities, each with five lesson streets and the ground's park, and a second calm area reachable from the doorstep with the route's ground out on all 401.
- The seal guarantee's flood (`tests/test_seals.gd`, each mouth seal taken away in turn to show it would be missed) holds on the suite's 24 seeds, and on the 144 as a throwaway sweep of the same test: 2018 checks and no failure over the 144.
- The dog walkers, `tests/probes/grassy_beaver_dog_walkers.gd` with the camera as in play: lesson (3)'s met on its street on 141 of 144 (seed 2 meets it elsewhere, nearest 30px), the second on her walk home on 144 of 144. A camera 23px ahead gives the same; the 31px sweep completed 112 of 144 seeds in the probe's 900 s (111 on the street, all 112 home) and the 46px sweep did not start.
- Day 2's doorstep (`tests/probes/grassy_beaver_day_two.gd`, its sample of 30 cities): 27 cities have a dead end at her doorstep's junctions and 3 none, 46 in all, 2 of them by a closure; no lesson street is shut or carries a seal or a closure where she settled in the tutorial park, and 0 of 1999 streets of her routes have both sidewalks shut.
- For the record, not as targets: the tutorial park is day 12's swing park in 61 of the 144 and its arc is open to requisition in 81 (the searched park was the swing park in 24 and open in 68).
- The opening shot before and after on seed 7 (zoomed out to half, so the route reads), four frames each from a burst starting a second into the shot: `docs/evidence/golden-sparrow-route-opening-shot-2026-11-29/`.

**What was rejected.** Keeping the search as a net behind the generator (the design's T10): nothing then catches a city the second opinion wrongly passes except `tests/test_seals.gd` in CI, which the design accepts. Keeping `tutorial_mouth_stub` for the flood's allowance: it would be a public member only a test reads (`tools/check_test_only_members.py`).

**Not decided.** Whether the shape should be 1 / 4 (above). The yeller's 23 missing days on the layout stay what the unused-calm rule does to a park next to his street, as the record grassy-beaver-golden-puffin measured.
