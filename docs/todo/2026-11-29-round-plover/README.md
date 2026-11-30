priority: next

# round-plover — The junction-overlap limit fails on about four cities in ten · filed 2026-11-29

**The defect.** The junction-overlap bound of `_test_cars_do_not_enter_a_junction_they_cannot_leave` in `tests/crowd_rig.gd` (at most 180 overlaps in 3600 frames, the rate before the rule was one frame in two) fails on about four cities in ten on every layout: with the run and the crowd on seed 4242, on main 4243 gives 208, 4246 184, 4248 200 and 4250 190, and on the head of the golden-sparrow pull request 4242 gives 193, 4246 227, 4248 182 and 4250 241. The rate is the same on both, so the count is a property of a city's junctions, not of the layout that moved the seeds; the review of pull request 1853 (golden-sparrow, one street then four) confirmed it on main.

**Read as:** the guarantee is that cars do not enter a junction they cannot leave on any city, so the bound is either measuring something a city can legitimately change (and is re-derived per city) or a real defect on those cities.

**Proposed, not asked for:** the band `next`, the filer's reading; the case's seed steps round it until this is settled.
