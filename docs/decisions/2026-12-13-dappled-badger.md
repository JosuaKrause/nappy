# dappled-badger — A uniform walker's corridor is drawn once, evenly · 2026-12-13

The whole entry "A uniform walker's lane draws no corridor weight it throws away", a defect a reviewer found while reading the pull request that made the crowd's corridor share a measurement (the record gentle-otter-calm-yak, pull request 2166). Not the player's request.

**What was wrong.** A walker's pick of a lane (`WalkerStrategy.choose_lane()`) drew a corridor in proportion to its busyness, and then, on a field that weighs its walkers uniformly (a scene recipe's `background.uniform_walkers: true`), drew a second one evenly and kept that. The first draw was spent and thrown away on every uniform call whose window has any busyness.

**Built.** The branch is decided before any draw: a uniform field makes only the even draw, any other field only the weighted one. What is drawn after it (the lane among the walkable offsets, the direction, the speed) is unchanged.

**What shifts.** A uniform recipe's initial placement does not go through this method and stands where it did. From a walker's first recycle at the edge of the field on, its own stream is one draw shorter, so where it re-enters comes out differently: the same kind of crowd, rolled again. The ordinary day is untouched, since its branch makes the one weighted draw it made before.

**Nothing was re-recorded.** The readers the item named as candidates (`test_crowd_coverage`, `test_scene_recipe_runtime`, `test_scene_recipe_install`) pass with no expectation moved, and the corridor-share probe was not edited. The four trailer recipes that set `uniform_walkers` were not filmed again.

**The test.** `tests/test_crowd_coverage.gd`, `_test_a_uniform_walker_draws_its_corridor_once_and_evenly`: 24 walkers on the hand-drawn street map, each against a twin generator with its seed. With the old order put back, the even draw matches on 5 of 24 and the case fails; the weighted half holds that an ordinary field still draws by busyness.

**Rejected.** Leaving the draw and saying so in a comment: it reads as intent and costs nothing to remove.
