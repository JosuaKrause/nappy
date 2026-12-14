# Rewrite the remaining seed-pinned suites on a mocked city

**Asked** (inbox #2130 in calm-magpie), direct quote: "how about mocking the city in those cases?" **Read as** (the filer's reading): a suite that pins a generated city by its seed tests the interaction it is about on a mocked city, which is the hand-drawn map rule (inbox #1172 in gray-dolphin) made for every seed-pinned case; a case that needs the day the generator plans, a realistic walk or a guarantee swept over cities keeps its generated city, with its header saying why; and a failing seed is investigated and never swapped (**writing-tests**).

**What exists today.** `tests/fixtures/drawn_street_map.gd` (`DrawnStreetMap.drawn()`) lays a street map, a home block (its notch is the ground the day's reach floods from), through-alleys, a swing park or zone, precincts and recipe trees, so the resistance director places a day's mark on it. `test_park_cordon`, `test_route_bag` and the cases of the two suites before them stand on it. The cases below are the ones that do not yet. The ones the earlier records settled are named so that nobody re-reads them as open.

## Open: read case by case, then draw it or say why it stays

Each suite is read first: a case that is one interaction is drawn in `DrawnStreetMap`; a case that needs the day the generator plans keeps its city, and the header says what the drawn map lacks.

- `tests/test_events_scheduler.gd` (`_CHOICE_CITY_SEED`).
- `tests/test_route_rules.gd` (`SEED`).
- `tests/test_walk_siting_spec.gd` (`SEED`, a city from `MapCache`, read by each case it opens): the rule it holds is that a siting reads the walk's own home-street rule, which a drawn city with a home holds exactly.
- `tests/test_repeatable_day.gd` (`SEED`, `RUN_SEED`, a city from `MapCache`): two walks of one day compared tick by tick, so a realistic walk; the header is read for whether it says why the city is real, and a mock is drawn only if the walk can be made on streets with a route.
- `tests/test_dawn_ambient.gd` (`SEED`): its map is already drawn, so what is pinned is the dawn's stream seed and not a city; the builder reads whether any case's expected result moves with that seed, and if one does, draws the case's ground so that it does not.

## Left on generated cities with a stated reason (not open)

- `tests/test_burnt_door.gd` (`SEED`) and `tests/test_resistance_placement_kinds.gd` (`BURNT_DOOR_CITY_SEED`, `MAST_CITY_SEED`): gentle-otter-amber-finch kept them, the headers saying that where the burnt door can be stood on and where each task's site is picked rest on the fronts, blocks and sidewalks a generator made and the events the day plans there.
- `tests/test_camera_start.gd`: gentle-otter-rosy-goose kept it on one fixed seed, since the opening shot plays the tutorial route and ground that `DrawnStreetMap` does not lay; the tutorial route is the generator's guarantee, held by `tests/test_generator.gd`.
- `tests/test_day13_guard.gd` (`SEED`, `PLACEMENT_SEEDS`, `RUN_SEED`, every case but the guard's walk round a building, which is drawn), `tests/test_checkpoints.gd` (`BASE_SEED`, the wiring case alone) and `tests/test_resistance_neighbor_walks.gd` (its cities and `ROAD_CASES`): gentle-otter-cozy-elk kept them, the headers saying what of the planned day each asks for that a drawn map does not hold.
- `tests/test_pursuer_on_foot.gd`'s whole encounter is the other item's (`the-whole-encounter-measurement-leaves-test-pursuer-on-foot.md`).

## Not this item's

`tests/test_route_tree.gd` (`BASE_SEED`, `SEEDS`) is the survivors builder's, as are `tests/fake_route_tree.gd`, `test_closure_planner.gd`, `test_corridor.gd`, `test_route_line_ground.gd`, `test_seals.gd`, `test_city_map_ground.gd`, `test_city_state.gd` and `test_narrow_target_pool.gd`: a pin found in one of them is reported there and not edited here.

**Each case is made the way writing-tests makes a realistic mock**: what the case asks of the city is read off a generated one once, and the committed suite holds only the drawn data. A case rewritten shows a mutation of the code it holds failing it (`tools/mutation-run.py`).
