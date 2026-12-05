# misty-heron — The raid's vans have a view check of their own · 2026-12-04

Queue entry misty-heron (filed 2026-11-23, band `later`, found by the review of pull request #1654).

**What was found.** `ResistanceHappenings._maybe_raid()` holds the day 10 raid back while either van's drawing box would show in her view, and separately while the patrol car's drawing box would show at either end of its beat. The beat is longer than the vans' offset from her door, so every view the raid cases aimed at a van also held an end of the beat, and the patrol car's check refused first. Deleting the vans' loop left `tests/test_resistance_happenings.gd` green.

**What was built.** `_test_the_raid_waits_for_each_van_to_be_out_of_her_view`, the mirror of the beat's case: for each van, a view that is exactly that van's drawing box. It first asserts the van would be drawn there and neither end of the beat would (else it would pass on the patrol car's check alone), then that the raid holds back, and that the same tick brings both vans and the patrol (3 instances) once the view looks at nothing.

**Measured.** With the vans' loop removed from `_maybe_raid()`, the suite fails the two waiting checks (one per van); with the loop restored it passes (43 checks, 0 failures).

**Picks.** The case runs on the suite's generated map, as its siblings do, and covers both vans in one loop rather than one case each. The band `later` and the case as the fix were the filer's proposals and were built as written; no player's words name this finding, so both stay open to the player's overturn.
