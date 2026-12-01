# coral-lemur — Day 8's burnt-shell arrow ends off the door the building draws: not reproducible, guarded · 2026-11-29

**The defect as filed.** The review of pull request 1853 (golden-sparrow, one street then four) reported that the red arrow of day 8's burnt-shell task ended 32 to 96 px (one to three tiles) off the entrance door its building draws, on 8 by 8 and 4 by 8 lots, and that the two burnt-shell cases of `tests/test_resistance_placement_kinds.gd` failed on seeds 4251, 4263, 4266, 4269, 4273 and 4277 and passed on 4242 to 4249. The test's `BURNT_DOOR_CITY_SEED` stepped round it.

**Not reproducible at `origin/main`'s head (`d90da8cb7`).** What was checked:

- The burnt-shell cases, run with `BURNT_DOOR_CITY_SEED` set to each of the six seeds in turn, pass on every one (280 checks, 0 failures).
- A probe over seeds 4242 to 4281, one city each, compared `CityFronts.way_in_behind()` with the column the front is drawn with (read off the pictures it was drawn with) on every front day 3's fire can catch on, about 900 per city: no mismatch on any seed.
- In the code, the way in (`Building.way_in_local_x()`) and the drawing (`_draw_front_overlay()`) read the same `Building._entrance_door_col()`, so they can differ only if the door is rebuilt between the two reads (`mark_covered_ground_cols()` rebuilds it); nothing does that after the arrow is placed.
- The cases also pass on 4251, 4263 and 4266 at `7ccc10ca9`, the commit before #1214 (the home block's drawing), so #1214 did not fix it. Which change did, if one did, is not established: the commits between the review of 1853 and the head were not bisected, and the reported failure may have rested on how the seeds were stepped.

**What was kept.** `tests/test_front_way_in_door.gd` builds one city for each seed from 4242 to 4281, runs no day, and asserts that the way in of every fire-catching front is on the column its building draws its door in, and that most such fronts draw a door at all, so the check is not vacuous. A one-column shift of `Building.way_in_local_x()` fails it. `BURNT_DOOR_CITY_SEED` is 4251, one of the seeds the review named.
