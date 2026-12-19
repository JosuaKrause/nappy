# downy-plover — Duplicate tests merged · 2026-12-19

The player said yes to the removals the audit's report left to judgement (inbox #2396 in jolly-otter). Each was tried first by breaking the code: where another test failed on every break too, the duplicate went; where only the named test failed, it stayed. Tests only, no `src/` change.

**Merged** (#2402):
- The name of what ended the day: `test_loss_cause` holds its form, `test_day_director` holds that the day sends the name of its own reason.
- The ground kept clear of walkers, opened again: the case is in `test_park_cordon_ground`, with one tile open beside one shut.
- The day's number on the summary: `test_summary_model` holds it, and the case that ran the whole day loop is gone.
- The ground's rotation: `test_ground_layers` alone holds it, since `test_atlas_ground` builds from a recipe that turns nothing.
- The scene recipes' start and end: three suites are one, `test_scene_recipe_lifecycle.gd`.
- The order of drawing: one narrower case went, since the test of every order fails on both breaks aimed at it.

**Kept, because nothing else fails on the break:** the margin the siting of events hands on (`spawn_siting`), the gap between the precinct's posts, both tests of the people in the park, the sweep of generated cities for her building's ground floor (`test_city_buildings`), and the chain of three in the order of drawing. The audit had called these duplicates from reading; the breaks say otherwise.
