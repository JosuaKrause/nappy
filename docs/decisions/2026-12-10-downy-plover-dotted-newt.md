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

**Fail without, pass with.** Each merge was tried as the audit asked: the game's code broken, both tests seen to fail, the one removed or changed, the other seen to fail still. The suites are the ones the break fails.
- The name of what ended the day: removing the hyphen replace in `LossCause` fails only `test_loss_cause` (3 checks). A day director that hands on no reason, or the wrong one, fails only `test_day_director`'s case, which now checks that the cause sent is the one `LossCause.of()` names for the reason the day holds.
  The director's hand-on of `EventManager.what_struck_her()` to `LossCause` had no case (replacing it in `DayDirector._loss_cause()` with "" failed no suite), so `test_day_director` has one: events that say `pelican` for a day lost to a cyclist row, whose cause sent must be what `LossCause` names for both. With the argument replaced by "" it alone fails, of `test_day_director`, `test_loss_cause`, `test_pelican`, `test_observers`, `test_day_loop` and `test_visit_counter`.
- The kept walk field: `held >= size - 1` in `KeptWalkField` fails only the new `test_park_cordon_ground` case (one tile open again beside one shut since); `held >= 0` fails it too.
- The day's number on the summary: a retry showing the next day's number, and a changed day line, fail `test_summary_model`'s lost-day case, which now checks the "Day 4 of N" line. The view side of the removed day-loop case (the label shows the model's body) stays held by `test_day_loop`'s other body checks.
- The ground's rotation: no rotation, a flipped 90 degrees and an ignored `rotation_degrees` each fail only `test_ground_layers`; `test_atlas_ground` passes all three, since it builds from a recipe that turns no component.
- The scene recipes' start and end: the merged suite runs every recipe and passes on the unbroken code (967 checks, 0 failures); dropping `_hand_played = true` in `begin()` fails it in 29 checks. The three suites' rows in `tests/suite_costs.txt` became one, their sum, for CI to refresh.
- The order of drawing, `test_unit_draw`: working ahead that never waits, and `among` ignoring the rows kept, each fail the every-order test's "no draw is begun twice" (and others), so the case "a piece is worked on after the lower touching pieces" went.

**Kept, and the break only that test catches:**
- The margin the siting of events hands on: `SpawnSiting`'s `_whole_view()` or `seen_from()` reading `camera_view()` instead of `placement_view()` fails only `test_spawn_siting`; the visible-view suite does not see the siting hand it on.
- The gap between the precinct's posts: spacing the placed posts three times as wide in `post_positions()` fails only `test_precinct_posts`; the bollards suite's case is arithmetic on the constant.
- The people in the park: dropping `ROOM` around the standing pictures in `_crowds()` fails only `test_park_people`, and the city handing on no standing pictures fails only `test_city_park_people`.
- The sweep of generated cities for her building's ground floor: dropping the city's `mark_as_her_building()` call fails only `test_city_buildings` (80 checks) of the ground-floor, generator and city-buildings suites, so the generator's and the ground-floor suites do not hold the guarantee.
- The chain of three in the order of drawing: a one-hop `next_towards` fails only that case and `test_unit_draw_in_steps`, no every-order test.
