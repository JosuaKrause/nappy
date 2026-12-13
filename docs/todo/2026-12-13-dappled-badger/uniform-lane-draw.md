# The uniform branch of `choose_lane()` draws a weighted pick and overwrites it

**What changes.** `WalkerStrategy.choose_lane()` in `src/crowd/walker_strategy.gd` picks its
corridor in one of two ways, decided before any draw: on a field that `weighs_walkers_uniformly()`,
`_rng.randi_range()` over the field's corridor range for the axis; otherwise
`CrowdLanes.pick_corridor_in_range(_rng, _map, vertical, range, false)`. The weighted call is no
longer made first on a uniform field. The rest of the method (the lane among the walkable offsets, the
direction, the speed) is unchanged, so only the one draw per call that was thrown away is gone.

**What it shifts, and what is re-recorded in the same pull request.** `setup_at()` never calls
`choose_lane()`, so a uniform recipe's initial placement (`Crowd._populate_uniform_walkers()`) does not
change. The shift starts at each walker's first recycle, in that walker's own generator: from then on
where it re-enters, its lane, direction and speed, and everything after them come out differently. The
ordinary day's stream is untouched, since its branch still makes exactly the one weighted draw. So the
same pull request re-records what reads a recycled uniform walker's stream. The candidates to check, none
certain, are the four recipes that set `uniform_walkers` (`scene-recipes/trailer-walk.json`,
`trailer-choice.json`, `trailer-birds.json`, `trailer-dog.json`) wherever a frame or a timing of theirs is
pinned (`tools/trailer/shots.json` names them), and the tests and the probe that hold a number read off a
uniform crowd (`tests/test_crowd_coverage.gd`, `tests/test_scene_recipe_runtime.gd`,
`tests/test_scene_recipe_install.gd`, `tests/probes/gentle_otter_crowd_corridor_share.gd`); two of these
probably read no stream value at all. `rg -I uniform_walkers` over `scene-recipes/`, `tests/` and `tools/`
lists every reader. A reader that fails on the shift is re-recorded with its new measurement, never
loosened. `docs/SCENE_RECIPES.md` needs no change unless a recipe's pictured crowd moves enough to say so.

**The test.** One suite case of behaviour, in the crowd's own suite and written by **writing-tests**, on
the draw order. On a uniform field, `choose_lane()` with a seeded generator leaves the corridor that the
first `randi_range(corridors.x, corridors.y)` of a twin generator with the same seed gives. It fails on
today's code, because the weighted `randf()` comes first and the `randi_range` is the second draw. A test
that only compares two busyness weightings would pass today, since the weighted call draws exactly one
`randf()` whatever the weights, and so is not the test. An ordinary field is checked too: its corridor is
the weighted pick of the twin's first `randf()`, so the case cannot pass by the branch being ignored. The
walker's state is read through its lane accessors (`corridor_index()`, `lane_index()`), not the
generator's internals.

**Built cold.** Read **crowd-traffic** and **writing-tests** first. Files: `src/crowd/walker_strategy.gd`
(the method), `src/crowd/crowd_lanes.gd` (`pick_corridor_in_range`, left alone),
`src/crowd/crowd_field.gd` (`weighs_walkers_uniformly`), `src/crowd/lane_mover.gd`
(`_choose_lane`, the caller). `./tools/test.sh crowd scene_recipe_runtime scene_recipe_install` for the
suites above; CI is the full run.
