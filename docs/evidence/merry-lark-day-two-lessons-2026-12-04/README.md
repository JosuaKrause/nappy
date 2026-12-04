# Day 2's lessons: what the probes counted

Evidence for the entry merry-lark, "Day 2's lessons" (the branch `feature-day2-lessons`, based on main at
`2175c980c`). Text only: a probe's printed lines, no pictures, since the claim is a count over cities and
not a look.

**What it shows.** Over seeds 1 to 30, day 2's route stands the pinch (`food_cart`) on every city, the
crossing in traffic (`repair_van`) on 29 and the crash at the bend on 29; the one city of each that does not
stand is named (seed 27: `RouteLineRule` refuses all eight tiles of the van's slot; seed 30: a street tree
stands across the crash's tile, so the mouth takes a rolled soft pair). No seal or closure stands on the
route or the streets it leaves open, and no lesson street is shut by bodies. Day 2's line walked out to the
second park, paced in it, and walked home at walking speed with the real `Baby` reaches the park, falls
asleep there and arrives home asleep on all 24 seeds of the city suites.

**Limits.** The walk runs no day clock and no nerve: it says the authored way can be walked, not that a
player wins it. `placement_rows.gd` was read for day 2 only (its sweep was stopped after day 2 to bound its
time): the day's total placed and moments are the same on main and on the branch (`rd-day-two.txt`); the
per-row tables printed only at the end of a sweep, so each row's density is not compared.
`placement_cells.gd` was not run.

**Files.**
- `day-two-planned.txt`: `tests/probes/grassy_beaver_day_two.gd`, seeds 1 to 30, every line it printed.
- `day-two-walk.txt`: `tests/probes/mossy_plover_day_two_walk.gd`, the 24 seeds of the city suites.
- `rd-day-two.txt`: the `RD 2` line of `placement_rows.gd`, the branch's then main's (seeds, placed, moments).

**Command.** `tools/test.sh probes/<name>.gd`, headless, at the head the pull request names.
