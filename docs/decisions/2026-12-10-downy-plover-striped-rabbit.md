# downy-plover — The city and events survivors held, one test in the suite of each module · 2026-12-13

The queue item "Hold the city and events survivors the audit left without a test" held 14 mutations that the audit's samples did not see caught. Eleven are now held by a test in the suite of the module the code is in, one is argued dead code and left to a builder, and two are open.

## What was and was not measured

All 14 were applied by exact text to a detached worktree and run against their own module's suite with `tools/mutation-run.py`, and every one survived the suites the audit named (each is `survived-named`). For the eleven held below, the test fails with its mutation and passes without it (clean baseline run first, worktree read clean after). `p2-end-clear-streets` was applied again with a probe test over 300 rolls of the area order and still survived; `p2-trunk-not-adopted` was applied and survived the named suites, and no test was attempted for it. `r2-going-back-not-called-off` is argued dead below.

**The whole-suite check was not made for these 14.** A group run of 13 against all 225 suites was stopped part-way (about 85 suites) because the run would have taken four to five hours, and the player's machine moves. A test in the module's own suite is wanted even when a composition suite also fails on the mutation (writing-tests: the real logic is checked once, in its own suite), so the whole-suite result decides no test here. Partial evidence only: with `p3-is-street-no-crossing` applied, many crowd, traffic and checkpoint suites fail (crossings stop being street tiles, which breaks the closed traffic pocket checks), so that mutation is caught elsewhere too; in the first 22 suites of the group without it, only `test_dawn_tutorial`, `test_day13_guard`, `test_events_placement` and `test_events_scheduler` failed, and which mutation each failure belongs to was not attributed.

`rl-moved-plan-not-reread` named a file that moved: the code is `_reading_of` in `src/events/model/street_rules/route_line_ground.gd`, and its suite is `tests/test_route_line_ground.gd`.

## The eleven with a test

| mutation | test | fails with it |
|---|---|---|
| `p1-cp-ignore-closed-tiles`, `p1-cp-area-reached-or` | `test_closure_planner.gd` `_test_a_fenced_parks_closed_ground_is_not_reached_through` | closing the second and third park leaves the judgement false; with the mutation a park is reached through closed ground (the one test fails under both; a case of its own for the second, walling in a calm park, never reached the judgement, since a park with no access street is dropped by `calm_areas()` first) |
| `p1-cp-places-not-required` | `test_closure_planner.gd` `_test_a_closure_may_not_cut_the_days_narrow_target_off` | a place walled in no longer makes the judgement false |
| `p1-nt-home-border-door-kept` | `test_narrow_target_pool.gd` (new) `_test_a_door_on_a_street_along_the_home_block_is_not_in_the_pool` | the home border's door enters the pool |
| `p1-co-carries-route-wide` | `test_corridor.gd` `_test_only_the_cells_a_route_runs_along_carry_it` | a cell at depth 1 carries the route |
| `p2-rim-absent` | `test_route_tree.gd` `_test_the_rim_leaves_out_an_absorbed_street` | an absorbed street is in the rim |
| `p3-is-street-no-crossing` | `test_city_map_ground.gd` (new) `_test_a_street_is_a_sidewalk_a_road_or_a_crossing` | a crossing is not a street |
| `p3-home-block-rect` | `test_city_map_ground.gd` `_test_the_home_block_is_its_whole_block_and_nothing_beside_it` | the block's far corner is not on the home block |
| `p3-state-advance-day` | `test_city_state.gd` (new) two cases on a requisitioning step | a step is taken a day late |
| `p2-thin-compare` | `test_seals.gd` `_test_thinning_takes_a_body_from_few_pairs_and_leaves_most_whole` | almost every pair is thinned (the fraction itself is not asserted); calls the private `_thin_soft_pairs` with a seeded generator, the reason stated in the test |
| `rl-moved-plan-not-reread` | `test_route_line_ground.gd` `_test_a_plan_moved_to_the_box_is_read_again_there` | a moved plan is answered from the stale reading |

`test_closure_planner.gd` reaches `ClosurePlanner._invariant_holds` through a private call, since the judgement is only observable through the planner's choice of closures; the reason is in the suite.

## Argued dead: `r2-going-back-not-called-off`

In `_run_the_crossing_warning` (`checkpoint_controller.gd`) the test `signf((here - _crossing.global_position).dot(_crossing.facing_now())) != _crossed_to` calls the warning off when she is on the side she came from. Every frame the walk back under the boom is also seen by `watch_the_door_lines`, which calls the same crossing off (`"she went back"`) when the crossing it finds is on the warning's own line. A door's three bodies cover the street kerb to kerb and a line through a door never extends past the door, so the side of the line flips only by crossing it inside a body's reach, which that second path already sees; and a game teleport (`times_put_down()`) returns before either runs. The only input that tells the two apart sets her down on the far side of the line with no crossing seen, which a walk cannot do (going round the end of the line means leaving the street through buildings). A test that did it, by a direct position write 500px along the line, was written and removed: its setup is a state the game cannot reach. The check at the top of `_run_the_crossing_warning` is dead code; removing it is a `src/` change for a builder, queued in the remaining item.

## The two open

- `p2-end-clear-streets` (`_end_is_clear`, `bars.streets.has(at)` dropped, `route_tree.gd`): a probe over 300 rolls of the area order on the hand-drawn fenced-park map found no difference, so no test was kept and equivalence is not argued. The chain walk's other check (`bars.ground.has(at) or bars.streets.has(at)`) may make the streets half unreachable there; a hand-laid tree whose chain runs along an area's streets would settle it.
- `p2-trunk-not-adopted` (`_grow_the_trunk`, `_adopt(...)` becomes `pass`): survived the named suites; no test was tried. The adoption is a no-op wherever the nearest coloured node's chain already has parents; the only reachable difference found is a tutorial day, where kept ground blocks the home-to-route edge, and no suite grows a tree on one with a hand-laid `TutorialRoute`. Left in the queue.
