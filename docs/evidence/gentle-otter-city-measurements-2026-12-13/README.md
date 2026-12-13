# Tree-lined share and dead-end and landmark counts over generated cities (gentle-otter, 2026-12-13)

**Claim.** What share of a generated city's ordinary streets is tree-lined, over fifty-four cities
(the thirty the figure was first read over and the twenty-four `tests/test_blocks.gd` once held a
quarter ceiling over), and how many dead ends and big buildings a generated city gets, over sixty-four
cities (the seeds `tests/test_generator.gd` once held two floors over, 1000 + 7919 a city). They are
the measurements the three checks stood in for; the suites now hold the placements' rules on drawn
cities and read no share or mean.

**Limits.** A measurement of these cities at this revision, not a guarantee for any other city. The
figures go stale when `StreetTrees`, the city generator (the lattice, the street kinds, the block
purposes, the dead-end and big-building placements, the calm zones) or `Tuning.CITY_BLOCKS` change
(the two probes' headers list them); run them again then and file a new folder.

**Where.** Source revision, the probes as they stand on the branch of the pull request that adds this
folder: 960d3cc4f010d15e2f3d3f41d14e9765f00e026f (the pull request's head is `refs/pull/N/head`, N being the
pull request's number).

**How.** `tools/test.sh probes/m115_tree_rarity.gd` and `tools/test.sh
probes/gentle_otter_city_counts.gd`, headless, one Godot each, no flags. Seeds: `m115_tree_rarity.gd`'s
`SWEEPS` (505050 + 13 a city, thirty cities; 90210 + 7 a city, twenty-four) and `gentle_otter_city_counts.gd`'s
`CITIES` (sixty-four).

**What was kept.** `tree-rarity-output.txt` holds the `M115` lines only (one per city and a SUMMARY per
sweep) and `city-counts-output.txt` the `OTTER_CITY` lines only (one per city and a SUMMARY); the boot
output and `[RunState]` lines are left out as unrelated. Footprint: 3 files, each under 10 KB.

**Reading it.** Tree-lined streets are 6.0% of a city's ordinary streets on average in the first sweep
(worst city 7.2%) and 5.8% in the second (worst 7.0%): no city is over the quarter, every city has
trees, every city gets its six runs. A generated city gets 6.08 dead ends on average (least 4, most 8,
none under the roll's minimum of 4) and 1.50 big buildings, the power station counted (least 1, most 2).
