# Poster density over ten generated cities (gentle-otter, 2026-12-13)

**Claim.** How many posters a generated city gets, and how much of the walk has one in view, read
over ten generated cities, on the first poster day (day 4) and the last day (day 14), and per day
pooled over all ten. It is the measurement the density floors of `tests/test_posters.gd` stood in
for; that suite now holds the rules on drawn walls and no longer reads a density.

**Limits.** A measurement of these ten cities at this revision, not a guarantee for any other city.
The figures go stale when the dawn's shares or kinds, what counts as a front, the city generator,
the route tree a dawn weighs by or `Tuning.VIEW_HALF_EXTENT` change (the probe's header lists them);
run it again then and file a new folder.

**Where.** Source revision, the probe as it stands on the branch of the pull request that adds this
folder: 109a68c06806ff4a4a373dbcc4ac1624d510c561 (the pull request's head is `refs/pull/N/head`, N
being the pull request's number).

**How.** `tools/test.sh probes/merry_elk_poster_density.gd`, headless, one Godot, no flags. The
cities are the probe's `SEEDS`: 4242, 90210, 7, 31337, 555, 1234, 98765, 2024 (the eight it first
read) and 4248, 90215 (the two the old floors stood on).

**What was kept.** `probe-output.txt` holds the probe's `MERRY_ELK` lines only (the per-city lines
`MERRY_ELK_SEED`, then per day the pooled `MERRY_ELK` and `MERRY_ELK_TEARS` lines); the run's boot
output and `[RunState]` lines are left out as unrelated. Footprint: 2 files, one under 5 KB.

**Reading it against the old floors** (view share on the first day 45%, fewest sheets on a route 2;
last day 78% and 10): on day 4 every city's view share is 52.9% or more, and the fewest sheets one
route passes is 1 in city 4242, 3 in city 7 and 4 or more in the rest; on day 14 the view share is
74.5% in city 4242, 75.3% in 90210 and 75.6% in 2024, below the old 78% floor, and 80.8% or more in
the other seven (the old floor held on the two cities it stood on, 88.1% and 81.7%); the fewest
sheets a route passes on day 14 is 14 or more everywhere.
