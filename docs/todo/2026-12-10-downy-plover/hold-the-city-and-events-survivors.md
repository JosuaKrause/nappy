# Hold the city and events survivors the audit left without a test

**Not asked; the filer's reading** (inbox #2103 in curly-dolphin, the audit's second question: which breakages no test fails on). The audit's overlap step for `src/city/`, `src/routes/` and `src/events/` left survivors that were never run against the whole suite; the record downy-plover-dotted-bison counts them and sorts each by class. The class "real gap" below is a candidate: **a survivor is a gap only once the whole suite has failed to catch it** (the test-audit skill), 10 of 30 survivors in the rest area and 2 of 10 in drawing were caught by suites the helper had not named. The plainer alternative, not chosen: leave them listed in the record and file nothing.

**Build it like pull request 2151** (the rest gaps): a test in the suite of the module the code is in, on a hand-drawn map or a stand-in (**writing-tests**: no seed searched for, other modules mocked), shown to fail with its mutation applied to `src/` and to pass without it, `git checkout -- src` after each and the status read clean; the pull request's table has the mutation, the test, and the failures with it.

**Order of work.** Apply each mutation below by exact text and run it against the whole suite (`tools/test.sh`; the sharded runner prints no suite beside a FAIL line, so a failure is placed by running the suites it names singly; waits for no other Godot run). Then, for each:
- **caught by some suite**: no gap; the record names the suite.
- **survives**: the test above, in the suite of the module.
- **survives and no input tells it from the original** (reachable inputs only; a replica or a sweep as in downy-plover-dappled-osprey): argued in the record, no test, as that record does for the residual back edge, and the dead code is reported as a `src/` change for the player.
A setting's value alone (the fraction itself, not the sense of its comparison) is left untested.

| mutation | where | change | what it breaks and why it was not caught |
|---|---|---|---|
| `p1-cp-ignore-closed-tiles` | `src/routes/closure_planner.gd` `_invariant_holds` | `blocked.merge(map.closed_tile_set())` becomes `blocked.merge({})` | a fenced park's closed ground is not counted as blocked when a closure is judged; `test_spent_park` owns the case and was outside the sample |
| `p1-cp-places-not-required` | same, `_invariant_holds` | `if not place_reached:\n\t\t\treturn false` becomes `pass` | a closure may cut the day's narrow resistance target off; no sampled day offers a cutting closure, so the case needs a hand-drawn strip where it does |
| `p1-cp-area-reached-or` | same, `_area_is_reached` | `Tile.is_calm(...) and grid.reaches(...)` becomes `or` | a calm area counts as reached when any tile of it is reached, calm or not |
| `p1-nt-home-border-door-kept` | `src/routes/narrow_target_pool.gd` `tiles` | the `if home_border.has(segment.key()): continue` is removed | doors on the home block's border are kept in the pool; only the day-9 door kind reads it, which the suites run never plan |
| `p1-co-carries-route-wide` | `src/routes/corridor.gd` `carries_a_route` | `_node_depth[node] == 0` becomes `<= 1` | tiles beside the route count as carrying it; nothing asks a tile at depth 1 |
| `p2-end-clear-streets` | `src/routes/route_tree.gd` `_end_is_clear` | `or bars.streets.has(at)` is dropped | a way may end along streets the bars hold |
| `p2-trunk-not-adopted` | same, `_grow_the_trunk` | `_adopt(path, _any_colour_of(path[0]))` becomes `pass` | the trunk is never joined to the tree |
| `p2-rim-absent` | same, `rim` | `or _absent.has(beside)` is dropped | streets a calm zone absorbed are offered as wall candidates |
| `p3-is-street-no-crossing` | `src/city/city_map.gd` `is_street` | `or type == CROSSING` is dropped | crossings stop being street tiles |
| `p3-home-block-rect` | same, `is_on_home_block` | `lot_rect(_home_block).has_point(tile)` becomes `_home_rect.has_point(tile)` | only the home's own notch, not its whole block, counts as the home block |
| `p3-state-advance-day` | `src/city/city_state.gd` `_can_advance` | `day >= step.from_day` becomes `day > step.from_day` | a step is taken a day later than its `from_day` |
| `p2-thin-compare` | `src/routes/seal_planner.gd` `_thin_soft_pairs` | `rng.randf() < SEAL_THINNING_FRACTION` becomes `>` | almost every soft pair is thinned instead of the fraction (a setting); the sense of the comparison is the gap, not the fraction's value, so a case with a stubbed generator holds it without restating the number |
| `rl-moved-plan-not-reread` | `src/events/model/street_rules/route_line_rule.gd` `_reading_of` | `if reading == null or reading.version != plan.line_version():` becomes `if reading == null:` | neither `_test_a_plan_read_once_is_read_again_once_it_moves` nor `_test_a_rule_that_read_the_walk_ahead_answers_as_one_asked_cold` (`tests/test_route_line_rule.gd`) fails; either the version check is unreachable on the tested paths or the tests do not see it |
| `r2-going-back-not-called-off` | `src/events/simulation/checkpoint_controller.gd` `_run_the_crossing_warning` | `if signf(...) != _crossed_to:` becomes `if false and signf(...) != _crossed_to:` | stepping back across the boom line does not call the warning off; `_test_walking_under_the_boom_sets_a_guard_on_her` (`tests/test_checkpoints.gd`) checks it and passes, perhaps because an earlier held-crossing path calls it off |

The mutations of `src/routes` and `src/city` were measured at origin/main 3d485f293 and those of `src/events` at aef19819b; confirm each text still occurs once before applying it, and rebase the mutation on the current code where it moved.

**Not in this item** (each stays as classed in the record): the equivalent `is-no-route-or` and the scar's second record, and three probably redundant guards (`cp-home-street-closable`, `cp-calm-area-no-access-ok`, `ce-edge-ignores-calm`), whose removal is a `src/` change the player decides.
