# perf-walrus-neighbor-seeds: report

43 cities, day 10, headless `--route` walks with the copied harness and the lap patch. Two full runs of every seed, both with `--after 90`. Nothing was committed, pushed or posted. The worktree's `src/` is back to clean, and my own runs have all ended.

The raw figures stayed on the measuring machine and are not kept; the throwaway patch is beside this file. The names below are that working folder's:
- `r1.json` and `r2.json` hold the per-run figures.
- `table.md` holds the table below.
- `lap-timing.patch` is main's lap patch plus nothing; `neighbor-seeds-probe.patch` is the full throwaway patch.
- `base/` and `base90/` hold the unpatched runs.
- `r1/` and `r2/` hold the logs, machine readings and frame records. `batch.sh`, `measure.py` and `table.py` are the scripts.

**Machine:** `tools/machine-quiet.py` read `quiet: true` before and after all 86 runs (load 0.015 to 0.07 a core).

## What was measured

- **Reached the mark:** all 43 seeds did, from 4.3 s to 45.1 s of day time. No seed was swapped or left out.
- **Run 1 and run 2:** run 1 carries the timings. Run 2 adds a second reading for every seed. Its probe has to compute the start's candidates at each placement call, so its whole-touch totals read about 3 ms high per call. Units figures are the same in both runs, and the spread is in the table.
- **The start:** at the touch, for each placement call in the touch (two calls where the first pass drew units, one otherwise), I recorded:
  - the walk field's candidate starts, filtered only by ground;
  - the day stream's state before that call.
- **Replay:** after the laps, I replayed each call on a copy of the stream with her put on the mark, then at eight points 36 px round it. The replay used `offered()`'s ground and band rule, the 400 px distance filter, the kept-start rule and `randi_range`. A position counts as "known" only if every call gives the start the touch took.
- **Control:** her real position replays to the real start on all 43 seeds, so the replay is faithful.
- **Where she is at the touch:** she stands 33 to 36 px from the mark.
- **Item 5 (one second before the touch) was not measured.** It needs a snapshot of the world a second earlier. Taking one would mean laying fields and drawing the start on ordinary ticks, which changes what the touch costs. I judged that not cheap and left it.
- **Run log:** on seeds 4242, 1234 and 67, the `contact` and `roll` lines are identical to an unpatched run with the same `--after 90`, in both of the patched runs (13, 11 and 13 lines).
  - An earlier comparison against an unpatched run with `--after 70` showed 2 extra lines on seed 1234. That was the longer run, not the patch.

## Table

Columns:
- "touch ms" is `_send_the_neighbor_home` in run 1, which includes the lay, start, units and spawn.
- "units ms" is run 1 / run 2, the draw of units along the neighbor's walk.
- "asked / drawn" is the units the walk asked for / all units drawn with those they pull in.
- "lay", "start" and "way" are the walk field's lay, the start's draw (`offered()` plus the pick), and the way that confirms her, which is outside the touch's total.
- "known" is how many of the 9 positions give the touch's start, with the number of placement calls in brackets.

| seed | mark at (s) | touch ms | units ms (1 / 2) | asked / drawn | lay | start | way | known (calls) |
|---|---|---|---|---|---|---|---|---|
| 1234 | 32.8 | 38.5 | 28.8 / 29.2 | 8 / 20 | 3.6 | 2.9 | 3.9 | 1 (2) |
| 4242 | 6.1 | 5.5 | 0.0 / 0.0 | 0 / 0 | 0.6 | 3.1 | 1.3 | 9 (1) |
| 67 | 8.3 | 8.8 | 2.0 / 1.9 | 6 / 36 | 0.7 | 2.9 | 1.2 | 9 (2) |
| 1 | 5.8 | 6.6 | 0.1 / 0.1 | 1 / 1 | 0.7 | 3.3 | 1.3 | 9 (2) |
| 2 | 16.5 | 10.1 | 1.3 / 1.3 | 3 / 4 | 2.6 | 3.0 | 3.1 | 9 (2) |
| 3 | 10.3 | 9.6 | 0.6 / 0.7 | 2 / 9 | 2.8 | 3.4 | 1.1 | 9 (2) |
| 4 | 8.7 | 6.7 | 0.2 / 0.2 | 1 / 1 | 0.8 | 2.9 | 1.2 | 9 (2) |
| 5 | 12.4 | 7.9 | 1.3 / 1.4 | 5 / 13 | 1.1 | 2.5 | 2.9 | 9 (2) |
| 6 | 4.3 | 22.9 | 16.9 / 17.1 | 5 / 13 | 0.7 | 2.6 | 1.0 | 9 (2) |
| 7 | 12.5 | 10.9 | 3.9 / 3.8 | 2 / 7 | 1.1 | 3.2 | 1.3 | 9 (2) |
| 8 | 12.5 | 11.8 | 4.2 / 4.5 | 3 / 12 | 1.1 | 3.8 | 1.3 | 9 (2) |
| 9 | 9.2 | 8.9 | 0.1 / 0.1 | 1 / 1 | 3.1 | 3.1 | 1.4 | 9 (2) |
| 10 | 12.0 | 13.4 | 1.4 / 1.3 | 5 / 26 | 5.5 | 3.7 | 1.7 | 9 (2) |
| 11 | 26.7 | 6.9 | 0.0 / 0.0 | 0 / 0 | 1.8 | 3.4 | 0.9 | 2 (1) |
| 12 | 11.6 | 8.6 | 0.2 / 0.2 | 1 / 3 | 2.0 | 3.2 | 2.6 | 9 (2) |
| 13 | 28.1 | 6.0 | 0.0 / 0.0 | 0 / 0 | 1.3 | 3.1 | 1.1 | 9 (1) |
| 14 | 23.6 | 6.6 | 0.0 / 0.0 | 0 / 0 | 1.2 | 3.6 | 2.8 | 9 (1) |
| 15 | 31.3 | 7.8 | 0.5 / 0.5 | 2 / 8 | 1.5 | 3.0 | 1.5 | 1 (2) |
| 16 | 6.1 | 8.6 | 2.2 / 2.2 | 3 / 6 | 0.4 | 3.1 | 1.7 | 9 (2) |
| 17 | 36.2 | 5.8 | 0.0 / 0.0 | 0 / 0 | 0.6 | 3.5 | 3.6 | 0 (1) |
| 18 | 7.0 | 4.1 | 0.0 / 0.0 | 0 / 0 | 0.2 | 2.3 | 2.3 | 9 (1) |
| 19 | 28.0 | 7.9 | 0.7 / 0.8 | 7 / 10 | 1.4 | 2.9 | 1.1 | 1 (2) |
| 20 | 26.1 | 11.0 | 1.3 / 1.4 | 7 / 18 | 3.5 | 3.3 | 1.1 | 1 (2) |
| 21 | 12.0 | 8.3 | 0.8 / 0.9 | 1 / 1 | 1.5 | 3.0 | 2.1 | 9 (2) |
| 22 | 7.0 | 11.3 | 3.8 / 3.8 | 2 / 10 | 1.8 | 2.8 | 2.2 | 9 (2) |
| 23 | 24.7 | 5.5 | 0.0 / 0.0 | 0 / 0 | 0.5 | 3.1 | 1.2 | 1 (1) |
| 24 | 5.6 | 12.4 | 6.0 / 6.0 | 3 / 4 | 0.7 | 2.9 | 3.1 | 9 (2) |
| 25 | 5.6 | 7.4 | 0.4 / 0.4 | 3 / 4 | 0.6 | 3.5 | 1.1 | 9 (2) |
| 26 | 18.0 | 6.1 | 0.1 / 0.1 | 1 / 2 | 0.6 | 2.6 | 1.5 | 9 (2) |
| 27 | 5.8 | 6.6 | 0.0 / 0.0 | 0 / 0 | 1.7 | 3.2 | 1.4 | 9 (1) |
| 28 | 5.4 | 9.6 | 2.2 / 2.1 | 3 / 4 | 1.2 | 3.5 | 4.9 | 9 (2) |
| 29 | 6.5 | 6.7 | 0.0 / 0.0 | 0 / 0 | 1.3 | 3.8 | 1.8 | 2 (1) |
| 30 | 8.5 | 4.8 | 0.0 / 0.0 | 0 / 0 | 0.4 | 2.7 | 3.0 | 9 (1) |
| 31 | 8.9 | 5.1 | 0.0 / 0.0 | 0 / 0 | 0.5 | 2.8 | 1.9 | 9 (1) |
| 32 | 45.1 | 8.0 | 0.0 / 0.0 | 0 / 0 | 3.4 | 2.8 | 0.4 | 1 (1) |
| 33 | 11.5 | 8.7 | 1.7 / 1.7 | 3 / 6 | 1.1 | 3.3 | 0.8 | 9 (2) |
| 34 | 5.6 | 6.8 | 0.7 / 0.8 | 3 / 5 | 0.6 | 2.7 | 1.1 | 9 (2) |
| 35 | 5.8 | 29.8 | 22.4 / 26.5 | 4 / 9 | 1.5 | 3.0 | 0.9 | 9 (2) |
| 36 | 6.7 | 7.1 | 0.7 / 0.7 | 3 / 4 | 0.7 | 2.9 | 1.3 | 9 (2) |
| 37 | 7.5 | 9.3 | 1.9 / 1.9 | 3 / 4 | 1.3 | 3.2 | 1.7 | 9 (2) |
| 38 | 5.6 | 6.7 | 0.0 / 0.0 | 0 / 0 | 2.2 | 2.9 | 1.4 | 9 (1) |
| 39 | 16.2 | 6.7 | 0.6 / 0.6 | 4 / 11 | 0.9 | 2.3 | 0.9 | 9 (2) |
| 40 | 6.1 | 16.6 | 8.8 / 8.8 | 3 / 4 | 1.8 | 3.2 | 1.1 | 9 (2) |

## Answer

- **Units in the touch, 8 ms or more:** 4 of 43 cities, 9.3%. They are seeds 1234 (28.8 ms), 35 (22.4 ms, 26.5 in run 2), 6 (16.9 ms) and 40 (8.8 ms).
- **Units in the touch, 10 ms or more:** 3 of 43, 7.0%: 1234, 35 and 6.
- **The spread across the cities** (units ms, run 1; run 2 is within 0.3 ms except seed 35):

| | median | 90th percentile | worst |
|---|---|---|---|
| units ms | 0.64 | 5.6 | 28.8 (seed 1234) |
| touch ms | 7.9 | 13.2 | 38.5 (seed 1234) |

  - Seed 24 reads 6.0 in both runs and seed 22 reads 3.8.
  - 24 of the 43 draw some unit along the walk. Of the 19 that draw none, 16 are single-call and 3 are two-call cities.
- **The bar of one city in ten:** at 8 ms it is 9.3% and at 10 ms 7.0%, both under 10%. The 8 ms count is one city away from the bar. A draw is lumpy: the heavy cases are each one unit costing 9 to 30 ms (`max_point` equals the sum of draws in each), not many small ones.
- **The units are the whole heavy part:** the heavy seeds' laps show it.

| piece | range over all 43 seeds |
|---|---|
| walk field's lay | 0.2 to 5.5 ms (never a lay over 10 ms) |
| start's draw | 2.3 to 3.8 ms |
| way that confirms her | 0.4 to 4.9 ms (seed 28 highest) |
| path home | about 0.1 ms |
| spawn | about 0.25 ms |

  - A lay over 10 ms (a walk field swept afresh) happened on **0 of 43** seeds. The highest was 5.5 ms on seed 10, which also takes 13.4 ms in all.
  - **No other piece is over 8 ms.**
  - Other tick-sized costs: the whole touch exceeds 12 ms on 6 seeds (6, 10, 24, 35, 40, 1234).
  - The start's draw is a near-constant 3 ms on every seed (2.3 to 3.8).
- **The start known ahead (item 4):** at the touch, all nine positions give the touch's start on **34 of 43 cities, 79%**. Nine cities do not: 1234, 17 and 23, 11 and 29 (2 of 9 each), and 15, 19, 20 and 32 (1 of 9 each); seeds 17 and 23 are 0 and 1 of 9. In the five seeds that are single-call and not known (11, 17, 23, 29, 32), the first pass already differs.
  - **Of the four heavy cities (8 ms or more), three are known (35, 6, 40) and one is not (1234, 1 of 9).**
  - The 36 px ring changes the start through the 400 px filter, which moves a handful of tiles in or out of the candidate list.
  - Item 5 (a second before the touch) is not measured, so there is no figure for a start known a second earlier.

What the numbers say about the bar: both planners' bar is one city in ten, and units of 8 ms or more are 9.3% here, units of 10 ms or more are 7.0%, and the 90th percentile of units is 5.6 ms. They say nothing about which design is better.

## Fork or oddity

None open. The first probe version replayed against the world after the draws, which made 3 control checks fail (seeds 1234, 24 and 67). I fixed it by recording each call's ground-filtered candidates at call time, outside the lap, and reran everything, so no earlier probe figures are in the table.

No helpers were started.