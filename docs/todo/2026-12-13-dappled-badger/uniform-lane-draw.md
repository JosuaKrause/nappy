# The uniform branch of `choose_lane()` draws a weighted pick and overwrites it

**What changes.** `WalkerStrategy.choose_lane()` in `src/crowd/walker_strategy.gd` picks its
corridor in one of two ways, decided before any draw: on a field that `weighs_walkers_uniformly()`,
`_rng.randi_range()` over the field's corridor range for the axis; otherwise
`CrowdLanes.pick_corridor_in_range(_rng, _map, vertical, range, false)`. The weighted call is no
longer made first on a uniform field. The rest of the method (the lane among the walkable offsets, the
direction, the speed) is unchanged, so only the one draw per call that was thrown away is gone.

**What it shifts, and what is re-recorded in the same pull request.** Removing one draw moves the
random stream of every uniform scene after it: where a recycled walker re-enters, its lane, direction
and speed, and everything after them from the same generator. The ordinary day's stream is untouched,
since its branch still makes exactly the one weighted draw. So the same pull request re-records what
reads the uniform stream: the four recipes that set `uniform_walkers`
(`scene-recipes/trailer-walk.json`, `trailer-choice.json`, `trailer-birds.json`,
`trailer-dog.json`) wherever a frame or a timing of theirs is pinned (`tools/trailer/shots.json`
names them; `rg -I uniform_walkers` over `scene-recipes/`, `tests/` and `tools/` lists every reader),
and any test or probe that holds a number read off a uniform crowd
(`tests/test_crowd_coverage.gd`, `tests/test_scene_recipe_runtime.gd`,
`tests/test_scene_recipe_install.gd`, `tests/probes/gentle_otter_crowd_corridor_share.gd`). A reader
that fails on the shift is re-recorded with its new measurement, never loosened. `docs/SCENE_RECIPES.md`
needs no change unless a recipe's pictured crowd moves enough to say so.

**The test.** One suite case of behaviour, in the crowd's own suite and written by **writing-tests**:
a uniform walker's lane does not depend on the weighted draw. Two fields that differ only in their
corridors' busyness (a main road weighted heavily against the same map's busyness made flat, or a stub
`CrowdLanes` busyness) are given the same seed and the same `roll`; on a uniform field the corridor,
lane, direction and speed that `choose_lane()` leaves are equal, and on an ordinary field they differ
(so the case cannot pass by the weight never mattering). The case reads the walker's state through its
lane accessors (`corridor_index()`, `lane_index()`), not the generator's internals.

**Built cold.** Read **crowd-traffic** and **writing-tests** first. Files: `src/crowd/walker_strategy.gd`
(the method), `src/crowd/crowd_lanes.gd` (`pick_corridor_in_range`, left alone),
`src/crowd/crowd_field.gd` (`weighs_walkers_uniformly`), `src/crowd/lane_mover.gd`
(`_choose_lane`, the caller). `./tools/test.sh crowd scene_recipe_runtime scene_recipe_install` for the
suites above; CI is the full run.
