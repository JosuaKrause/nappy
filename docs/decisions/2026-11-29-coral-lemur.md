# coral-lemur — Day 8's burnt-shell arrow ends off the door the building draws: not reproducible, guarded by the burnt-shell cases · 2026-11-29

**The defect as filed.** The review of pull request 1853 (golden-sparrow, one street then four) reported that the red arrow of day 8's burnt-shell task ended 32 to 96 px (one to three tiles) off the entrance door its building draws, on 8 by 8 and 4 by 8 lots, and that the two burnt-shell cases of `tests/test_resistance_placement_kinds.gd` failed on seeds 4251, 4263, 4266, 4269, 4273 and 4277 and passed on 4242 to 4249. The test's `BURNT_DOOR_CITY_SEED` stepped round it. The failure was in the day-8 flow, where the arrow's tip fell back to the shell's own x (the review's probe); the building's way in and its drawn door were the same column.

**Not reproducible at `origin/main`'s head (`d90da8cb7`).** What was checked:

- The burnt-shell cases, run with `BURNT_DOOR_CITY_SEED` set to each of the six seeds in turn, pass on every one (280 checks, 0 failures). They fail on the main the review ran on (`d06794e40`).
- A probe over seeds 4242 to 4281, one city each, compared `CityFronts.way_in_behind()` with the column the front is drawn with on every front day 3's fire can catch on, about 900 per city: no mismatch on any seed. That probe also passes on the old main, because the way in and the drawn door never differed; the failure lay in the flow, not in the front, so it is not the guard.
- The cases also pass on 4251, 4263 and 4266 at `7ccc10ca9`, the commit before #1214 (the home block's drawing), so #1214 did not fix it.

**What changed it is not established**: the commits between `d06794e40` and the head were not bisected.

**The guard** is the burnt-shell cases of `tests/test_resistance_placement_kinds.gd` at `BURNT_DOOR_CITY_SEED` 4251, one of the seeds the review named: they ride day 8's recorded scar and its fallback and check the arrow's tip is on the drawn door's column, and they fail on the old main. A separate sweep over seeds was not kept: it repeated the same door check and cost about 36 s of CI.
