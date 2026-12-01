# Her route: the figures the scheduler suite's route check rests on

The evidence for the scheduler suite's `_test_the_late_days_put_the_top_rungs_hunters_on_her_route`
(`tests/test_events_scheduler.gd`; the reading is `tests/route_difficulty.gd`, the probe
`tests/probes/round_yak_route_difficulty.gd`), taken on today's main.

## Claim and limits

- **Claim:** on the streets of every route of the day's route tree ("her route"), over the ten cities of the ramp
  probe (4242, 77, 1301, 90210, 90241, 90272, 90303, 90334, 2024, 31337), every day planned cold the way the scheduler
  suite plans a day (`GameDawn` on a fresh city, the suite's stream of the city's seed, the city's own mast sites),
  act IV's days (12 to 14) against act I's (1 to 3): the share of events that are the top rung's hunters
  (`EventDef.hunts_for_her()`: the roadblock's guard and the two vans), the share that end the day or pursue her as
  they stand cold, and the price of one pass of an event (the cost table's awake pass at the nearest line, a pass under
  the decay counted as nothing, rows that pursue or wait for her left out of the price).
- **What the share is.** In acts I and IV no event that ends the day or pursues her stands on her route on any of the
  ten cities (cold, acts II and III hold at most 1.2% on five cities); the whole of the share is the hunters. It is a
  fact of which rows the acts offer, read at the rung's ceiling off each row's own answers and not off a dawn planned
  at that heat, which would place more patrols. Act III's share (16.6% pooled) is above act IV's (15.0%): the claim is
  act IV against act I, not a ramp.
- **The price is not asserted by the suite.** A scheduler that plans every day as day 1 gave a pooled ratio of 1.19 on
  the five suite cities (the review of the pull request), above the real scheduler's 1.16, so no bar on it tells a
  harder scheduler from one that is not.
- **Limits.** The dawn here has no closures, holds, region wall or seals (the suite's dawn has none), so its count on
  her route differs from silver-ferret's; the figures agree in direction and size. Day 1 is the ordinary tree, not the
  tutorial route. A plan on an open lot's cell is placed on her route by its own tile, where the game takes the
  nearest tile of the cell. The moments the director sends ahead of her are not placed and not read.
- **Machine:** `tools/machine-quiet.py` said BUSY before each run (CPU load 6.5 to 8.1 on 8 cores). Nothing here is a timing.

## Tree, command

- Tree `2dc0e42b1651642ace76e87204201e75fc321c02` (origin/main) with the branch's `tests/` files; Godot 4.7.2, headless, one engine run at a time.
- `tools/test.sh probes/round_yak_route_difficulty.gd` (one run), output `raw/route_difficulty.log`:
  `ROUTE <city> day|act <d|a> <placed on her route> <priced> <paid an event> <share ends or pursues> <share hunters>`
  and `CITY <city> day <d> <non-ambient events placed in the whole city>`.
- `raw/mutations.txt`: the two mutations of the scheduler the check is shown to fail on, and the one the review ran.

## Readings

Pooled over the ten cities (events added; the pass price the mean over the events with a pass):

| act | events on her route | paid an event | share of hunters |
|---|---|---|---|
| I (1-3) | 628 priced | 2.27 | 0.0% |
| II (4-7) | 1031 priced | 2.55 | 3.8% |
| III (8-11) | 857 priced | 2.55 | 16.6% |
| IV (12-14) | 653 priced | 2.84 (1.25 times) | 15.0% |

Per city the share of hunters is 0.0% in act I on all ten and 10.0% (90272) to 20.0% (77) in act IV. Pooled over every
five of the ten cities (252 pools) act IV's share exceeds act I's by 12.9 points or more; the bar is five points. On the
five cities the suite uses (4242, 77, 1301, 90210, 90241) act IV is 16.0% against 0.0%.

The count floor (the last day places no fewer events than the first, the whole city's non-ambient placed): pooled over
the suite's five cities 648 against 544, and **all 252 five-city pools of the ten hold it** . It does not hold on every city alone: the ramp probe's day-14-over-day-1 ratio is 0.95 (2024)
and 0.99 (90241) on two cities.

The pass price per city alone, act IV over act I: 77 1.65, 1301 1.29, 2024 1.58, 4242 1.37, 31337 0.70, 90210 0.88,
90241 0.82, 90272 1.76, 90303 1.33, 90334 1.17, so one city's mean is noise (a city's route holds 50 to 90 events in
an act); pooled over the five suite cities 1.16 times (2.75 against 2.37).
