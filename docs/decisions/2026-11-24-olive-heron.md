# olive-heron — A bare Camera2D in a test is given the physics process mode · 2026-12-04

The entry (filed 2026-11-24 from a review of the work merged that day) said `tests/test_run_config.gd`
built a `Camera2D` under a `Stroller` with the default idle `process_callback`, so that with physics
interpolation on the engine printed `WARNING: Camera2D overridden to physics process mode due to use of
physics interpolation.` (`scene/2d/camera_2d.cpp:88`) and the run went on. The godot skill leaves no
engine warning standing (woolly-finch 19).

## What was built

Every test, rig and probe that builds a bare `Camera2D.new()` sets
`camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS` where it is made, as the scene's own
camera does (`process_callback = 0`) and as most suites already did. The ones that lacked it were the
first camera in `test_run_config.gd`, and those in `test_invincible`, `test_patrol_vanish`,
`test_no_pop_in`, `test_resistance_placement_kinds`, `test_trailer_flags`, `test_day_director`,
`test_atlas_loading`, `test_still_watch`, `test_visible_view`, `test_scene_recipe_runtime` and the probes
`m128_park_beats` and `m213_far_end`. No file under `src/` changes: every `Camera2D` the game builds already
sets the callback or turns physics interpolation off for itself.

## Measured

The engine prints the warning once per process. Run before the change, the suites above printed it once,
at `test_atlas_loading.gd`'s `_test_each_parent_has_a_page_of_their_own`, the first of them to reach a bare
camera in that run's order, and not at `test_run_config.gd`. After the change `tools/test.sh` over the same
suites plus `scene_recipe_runtime` prints no `Camera2D overridden` line and ends with 0 failures. A sweep of
every `Camera2D.new()` under `src/` and `tests/` for the callback or an interpolation switch within five
lines finds none without.

## Open to the player's overturn

The fix is the entry's own, applied to every bare camera and not only the one it names, since the warning
prints once per process and so stands wherever the first bare camera of a run is. Not touched: the
`WARNING: --parent: ... is neither mother nor father` lines `test_trailer_flags` prints, which are the game's
own `push_warning` for a bad flag fed on purpose.
