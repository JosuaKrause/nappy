# Day 2's lessons: what the probes counted

Evidence for the entry merry-lark, "Day 2's lessons" (the branch `feature-day2-lessons`, based on main at
`6af4430dd`). Text only: a probe's printed lines, since the claim is a count over cities and not a look.

**What it shows.**
- **Lessons stand** (`day-two-planned.txt`, `tests/probes/grassy_beaver_day_two.gd`, seeds 1 to 30): the pinch
  (`food_cart`) on every city, the crossing in traffic (`repair_van`) on 29 and the crash at the bend on
  29; the one city of each that does not stand is named (seed 27: `RouteLineRule` refuses all eight tiles of
  the van's slot; seed 30: a street tree stands across the crash's tile). No seal or closure stands on the
  route or the streets it leaves open, and no lesson street is shut by bodies.
- **Density** (`four-measures-branch.txt`, `four-measures-main.txt`, `tests/probes/merry_lark_four_measures.gd`
  on 18 cities, each day handed its tutorial route as the game hands it, on main and on the branch, the same probe
  on both): day 2 goes from 98.5 to 98.8 placed a city, from 21.4 to 23.3 on the route, from 20.6 to 20.8 at most
  inside the stream radius (mean 9.4 on both) and from 6.1 to 5.7 at most on screen (mean 0.98 to 0.99). Days 1,
  4, 9 and 14 are the same on both trees.
- **The walk** (`day-two-walk.txt`, `tests/probes/mossy_plover_day_two_walk.gd`): day 2's line walked out to the
  second park, paced in it and walked home at walking speed with the real `Baby` reaches the park, falls asleep
  there and arrives home asleep on all 24 seeds of the city suites.

**Limits.** The walk runs no day clock and no nerve, and moves her by setting her position with physics off, so
it passes through bodies: it does not show that the pinch can be squeezed past or that the van's sidewalk sends
her across (`RouteSidewalkRule` and `RouteLineRule` hold those), only that the authored way leads to the park
and sleep. The density probe's counts are of placed plans and of those near the route tree's cells, not of what a
player met walking; the figures are over 18 cities and differences of a few tenths are inside the noise of a
re-drawn city. `placement_cells.gd` was not run, and the route-rules probes (`route_ends_at_park.gd`,
`seal_end_cells.gd`) were not run on this change.

**Command.** `tools/test.sh probes/<name>.gd`, headless, at the head the pull request names.
