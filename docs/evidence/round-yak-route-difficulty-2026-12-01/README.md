# The difficulty test on her route: the figures its bars rest on

The evidence for the scheduler suite's `_test_a_late_day_is_harder_to_meet_on_her_route`
(`tests/test_events_scheduler.gd`; the reading is `tests/route_difficulty.gd`, the probe
`tests/probes/round_yak_route_difficulty.gd`), taken on today's main.

## Claim and limits

- **Claim:** on the streets of every route of the day's route tree ("her route"), over the ten cities of the
  ramp probe (4242, 77, 1301, 90210, 90241, 90272, 90303, 90334, 2024, 31337), every day planned cold the way the
  scheduler suite plans a day (`GameDawn` on a fresh city, the suite's stream of the city's seed, the city's own mast
  sites), act IV's days (12 to 14) against act I's (1 to 3): the price of one pass of an event (the cost table's
  awake pass at the nearest line, a pass under the decay counted as nothing, rows that pursue or wait for her left out
  of the price) and the share of events that end the day, pursue her or hunt her at the lethal rung.
- **Limits.** The share is the rung's ceiling read off each row's own answers (`EventDef.hunts_for_her()`), not off a
  dawn planned at that heat, which would place more patrols. The dawn here has no closures, holds, region wall or
  seals (the suite's dawn has none; the silver-ferret probes planned them), so its count on her route differs from the
  record's: the figures agree in direction and size, not number for number. The moments the director sends ahead of
  her are not placed and are not read.
- **Machine:** `tools/machine-quiet.py` said BUSY before each run (CPU load 8.1 on 8 cores, five Godot processes in the
  top). Nothing here is a timing.

## Tree, command

- Tree `96ca109056107df0f044f29844afc55081c49a29` (origin/main) with the branch's `tests/` files; Godot 4.7.2, headless, one engine run at a time.
- `tools/test.sh probes/round_yak_route_difficulty.gd` (one run, 252 s on the suite's own clock), output
  `raw/route_difficulty.log`: `ROUTE <city> day <d> <placed on her route> <priced> <paid an event> <share>` and the
  same per act (`ROUTE <city> act <a> ...`, the act's days added together).
- `raw/mutations.txt`: the two mutations of the scheduler the test is shown to fail on.

## Readings

Pooled over the ten cities (events added, the pass price the mean over the events with a pass):

| act | events with a pass on her route | paid an event | share that ends the day or pursues (rung) |
|---|---|---|---|
| I (1-3) | 628 | 2.27 | 0.0% |
| II (4-7) | 1031 | 2.55 (1.12 times) | 4.1% |
| III (8-11) | 857 | 2.55 (1.12 times) | 16.9% |
| IV (12-14) | 653 | 2.84 (1.25 times) | 15.0% |

Per city, act IV's pass over act I's: 77 1.65, 1301 1.29, 2024 1.58, 4242 1.37, 31337 0.70, 90210 0.88, 90241 0.82,
90272 1.76, 90303 1.33, 90334 1.17. **A city alone reads act IV's pass dearer than act I's on 7 of ten**, so one
city's mean is noise (a city's route holds 50 to 90 events in an act); pooled over every five of the ten the ratio is
above 1 in all 252 pools (least 1.02). The five the suite uses (4242, 77, 1301, 90210, 90241): 1.16 times (2.75
against 2.37). The share, per city: act I 0.0% on all ten, act IV 10.0% (90272) to 20.0% (77), act III least 9.1%
(90303); the bar is five points more, half the least gap.

The count floor (the last day places no fewer events than the first, the whole city's non-ambient placed): the ramp
probe's day-14-over-day-1 ratio on the ten cities is 0.95 (2024) and 0.99 (90241) on two, 1.05 to 1.51 on the rest, so
the floor is asserted pooled over the five cities and does not hold for every city alone.
