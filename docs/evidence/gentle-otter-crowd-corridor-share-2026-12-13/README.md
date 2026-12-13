# The main road's share of the crowd's walkers over eleven generated cities (gentle-otter, 2026-12-13)

**Claim.** How the main road's walkers compare with the busiest other corridor's on day 1, as an
ordinary day and as a uniform one (a scene recipe's `uniform_walkers`, the walkers doubled), read over
eleven generated cities and five morning seeds each, with the field centred on the pavement beside
the main road. It is the measurement the ratio check of `tests/test_crowd_coverage.gd` stood in for
(under 1.25 on the uniform day, above 1.25 times that on an ordinary one, on one recipe city); that
suite now holds the rules (a uniform day's corridors of an axis differ by at most one walker; an
ordinary day's walker stands on the corridor its own draw weighs out) on a hand-drawn map.

**Limits.** A measurement of these eleven cities at this revision, not a guarantee for any other
city. The figures go stale when the corridors' busyness, the corridor draw, the uniform population,
the field's size, the day's walkers or the city generator change (the probe's header lists them); run
it again then and file a new folder. The field is centred on the main road; round the doorstep the
main road is out of the field in some cities (city 4242's reads 0 there), which is why it is not.

**Where.** Source revision, the probe as it stands on the branch of the pull request that adds this
folder: 9bab560656177661298a9bd4ee0ef9ae4b5e377c (the pull request's head is `refs/pull/N/head`, N
being the pull request's number).

**How.** `tools/test.sh probes/gentle_otter_crowd_corridor_share.gd`, headless, one Godot, no flags.
The cities are the probe's `SEEDS`: 4242, 90210, 7, 31337, 555, 1234, 98765, 2024, 4248, 90215 and
1917501 (the city `tests/test_crowd_coverage.gd` generates); the mornings are day seeds 11 to 15.

**What was kept.** `probe-output.txt` holds the probe's `GENTLE_OTTER` lines only (a line per city,
the pooled line, the recipe map's line, and a `GENTLE_OTTER_UNIFORM` line per city and for the recipe map); the run's boot output is left out as unrelated.
Footprint: 2 files, one under 5 KB.

**Reading it against the old check.** On the uniform day every city reads 0.82 to 0.84, under the old
1.25 cap (the recipe map 0.98). On an ordinary day the mean is 1.67 (the recipe map 1.75), but a
city's mean is as low as 1.15 (city 98765) and its lowest morning 0.89, under the old floor of 1.25
times the uniform figure (about 1.04); the lowest mornings of cities 90210, 2024 and 90215 are 1.05
to 1.07, within 3% of it. The old check held on its one city by that city's draw.

**The uniform day's other two shares** (`GENTLE_OTTER_UNIFORM`, the two majority checks the suite's recipe
case held): every city's lanes hold both headings (every lane), and 0.83 to 0.87 of the walkers cover
more than a pixel in a second (the recipe map 0.90); the rest are held by a neighbour. Both now stand
in the suite as exact rules on the drawn map (each walker walks the heading its place rolls; a walker
with nobody near walks a walker's distance).
