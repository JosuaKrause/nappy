# gentle-otter: the events suites' measurements, read over generated cities

**What this is.** The figures of the measurements that `tests/test_events_placement.gd`,
`tests/test_events_scheduler.gd`, `tests/test_scripted_phase.gd` and `tests/test_nearby_plans.gd` once held as
floors, ceilings, bands and majorities, now read by probes under `tests/probes/` that no suite runs. Each
figure is one reading of one build, a measurement and not a guarantee: it says what the placement and the
draws did on the cities named, and says nothing about a city it did not read.

**Where.** Source revision `55024e97b2d059bd209a78c84e747f12a0e89eba`, the merged head the probes were read at, which holds all four (and `refs/pull/N/head` of the pull
request that carries it, whose head also holds these files).

**How.** Each probe ran headless through `tools/test.sh` in an agent worktree, one run at a time:

| Probe | Command | File here |
|---|---|---|
| `tests/probes/gentle_otter_events_placement.gd` | `tools/test.sh probes/gentle_otter_events_placement.gd` | `placement.txt` (the `GENTLE_OTTER_PLACEMENT` lines: cities 4242, 90210, 7, 31337 and 555, days 1, 5, 8, 11 and 14, then pooled) |
| `tests/probes/gentle_otter_events_scheduler.gd` | `tools/test.sh probes/gentle_otter_events_scheduler.gd` | `walls-and-counts.txt` (the `GENTLE_OTTER_WALLS` lines: cities 4242, 77, 1301, 90210 and 90241, days 9, 11 and 13; the `GENTLE_OTTER_COUNT` lines: events placed on days 1, 3, 7 and 14, per block, and the last day's count over the first's) |
| `tests/probes/gentle_otter_small_draws.gd` | `tools/test.sh probes/gentle_otter_small_draws.gd` | `small-draws.txt` (the `GENTLE_OTTER_SMALL` lines: 4000 rolls of a three-to-one draw, and 800 asks of `NearbyPlans` over the plans scattered with seed 91) |
| `tests/probes/round_yak_route_difficulty.gd` | `tools/test.sh probes/round_yak_route_difficulty.gd` | `route-difficulty.txt` (the `ROUTE` and `CITY` lines of ten cities and fourteen days: the share of the events on her route that hunt at the top heat's rung, by day and by act) |

The cities are named in each probe and its lines; the days' rng is `hash("city:day")`, the suites' own formula.

**What was kept and why.** The lines each probe prints and nothing else of the runs (the runner's own output
is left out). The poster density probe's figures are in `docs/evidence/gentle-otter-poster-density-2026-12-13/`.

**Limits.** The shares move with the catalogue, the declared density, the weights and the city generator
(each probe's header lists what makes its figures stale), and one city's figures differ from the pooled ones
by more than a test's margin could hold: that is why they are a measurement.

**Footprint.** 5 files (this README and four text files), each far under 1 MB.