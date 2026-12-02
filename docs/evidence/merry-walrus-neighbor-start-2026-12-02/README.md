# Day 10's neighbor start without most of its hitch: the walk field kept as the draws shut ground, and the band's OPEN_TO_IT in one cheap read

Evidence for the queue entry merry-walrus (the lag; speckled-elk #1811), the item `place-the-task-in-pieces.md`, its
second bullet: `ResistanceDirector._begin_step()` placing day 10's neighbor start took 33 to 38 ms on seeds 4242 and 1234 and
15 to 23 ms on seed 67.

**Claim.** The touch's `resistance` bucket on day 10 is 12 to 13 ms smaller on seeds 4242 and 1234 and 8.5 ms smaller on seed 67 in
a windowed `--route` walk, and the frame that holds it 14 to 15 ms smaller on seed 4242, 12 ms (and 4 ms in the second round, whose frame carries a
swap wait the bucket does not) on seed 1234 and 8 to 9 ms on seed 67, **with every placement kept**. What is left of the 20 ms is the units drawn along the walk (about 12 ms on seeds 4242 and 1234),
which cannot move to the dawn because the walk is only known once the start is drawn.

| windowed, day 10, touch frame | seed 4242 | seed 1234 | seed 67 |
|---|---:|---:|---:|
| `resistance` bucket, main (two runs) | 32.7, 32.7 ms | 33.8, 33.8 ms | 15.8, 16.3 ms |
| `resistance` bucket, change (two runs) | 19.8, 19.5 ms | 21.4, 21.6 ms | 7.4, 7.6 ms |
| frame, main | 50.3, 49.6 ms | 48.7, 49.3 ms | 31.8, 30.9 ms |
| frame, change | 36.6, 35.1 ms | 36.3, 45.0 ms | 22.4, 22.7 ms |

(`analysis.txt`, from `analyze.py`: the touch frame is the frame with the largest `resistance` bucket of the run.) The run's other large
frames (a 55 to 67 ms frame on each seed is not the neighbor's) are not touched by this change and stay in the records.

## The lap (a throwaway timing of the pieces, headless, never committed)

`_send_the_neighbor_home()` on `main`, one run per seed, two laps each; the pieces are the sums over the passes (pass 0 lays the walk, the units along it
are drawn, and where they drew any a second pass lays it again from the same start):

| piece | seed 4242 | seed 1234 | seed 67 |
|---|---:|---:|---:|
| the walk field (`CityMap.walk_field()`), swept again in each pass | 10.1 ms (two sweeps of 5.0 and 5.1) | 10.7 to 13.2 ms (two) | 5.7 to 9.1 ms (one) |
| the start's draw: the band over the sidewalk list (0.9 to 1.3 ms) and `OPEN_TO_IT` asked of the 1450 to 1565 band tiles (4.9 to 6.4 ms) | 5.8 ms | 5.9 to 7.5 ms | 5.1 to 7.7 ms |
| the units along the walk, drawn (`_draw_the_ground_along()`, `EventsAhead.draw_the_ground_round()`) | 13.1 ms (12.6 in pass 0) | 10.0 to 11.4 ms (9.1 to 10.5 in pass 0) | 1.6 to 2.3 ms |
| the ground shut, as dictionaries (`_neighbor_walk_shut()`, `_neighbor_walk_on_foot()`), once a pass | 0.8 and 0.9 ms | 1.1 and 0.9 ms | 1.3 and 1.1 ms |
| the walk laid, the neighbor spawned | under 1 ms | under 1 ms | under 1 ms |
| whole | 30.8 to 31.8 ms | 28.4 to 34.9 ms | 14.7 to 22.8 ms |

At the dawn `_ask_ahead_for_the_task_ground()` already swept the same field once (and asked the start's `LEGAL_GROUND`), so the touch's
first sweep was the second of the same ground less the 54 to 72 tiles the draws since the dawn shut (none opened again). **The cuts follow the lap:**

1. **The walk field is kept** (`KeptWalkField`, made over by `WalkFieldRepair`): the dawn's sweep is the one the touch starts from, made over for the 54 to 72
   tiles shut since (0.6 to 1.7 ms against a sweep of 5.5 to 8.4 ms), and the second pass's, where the draw shut a few more or none, 0.1 to 0.2 ms. Checked in the run
   against a fresh sweep at each of the three lays on the three seeds: equal every time (a temporary assertion, not committed).
2. **`OPEN_TO_IT` of a tile `LEGAL_GROUND` already passed is read off the day's record alone** (`SpawnSiting.is_open_where_legal()`, `WorldMap.is_clear_today()`): the
   benchmark of the 10820 sidewalk tiles of seed 4242 (one throwaway probe) is 2.63 us a tile through `allows(OPEN_TO_IT)`, 1.40 us through `passable()`, 0.11 us read off the
   soft seals and bodies; the band's 1500 tiles cost 4.9 to 6.4 ms, which that rate puts at about 0.2 ms (not lapped again on its own: the headless totals below hold it).

**The dawn's cost is unchanged** (`_ask_ahead_for_the_task_ground()` laid over `main` and the change, headless, one lap per seed): 24.8, 25.1 and 24.7 ms on `main`, 25.2,
25.5 and 25.2 ms on the change (the tiles of the carriageways are listed once instead of at each lay; the dawn's lay is a sweep and a copy of the shut set).

**After, headless, `_send_the_neighbor_home()` whole:** 34.7, 28.2 and 19.7 ms on `main` (seeds 4242, 1234, 67), 21.9, 20.1 and 9.9 ms on the change.

## What kept the placement

- `probes/director_placement_fingerprint.gd` (`tests/probes/`, 2359 `DP` lines: every placement entry point of the resistance and the events' director half, seeds 4242, 77
  and 90210, days 1 to 14) prints the same lines on `main` and on the change (`diff` empty). 27 of the lines are the neighbor's.
- The run log's `contact`, `roll` and `ahead` lines of each windowed run are in `lines/`: five of the six pairs of runs are the same lines, including the neighbor's start
  ("the neighbor is 87 tiles of walk from home at (116,135)" on seed 1234). **The sixth** (seed 1234, second round) differs in one number of one line,
  the loose dog's "from 434px in front of her" against "433px" (`lines/`, `diff` of the two files; line 178 of the seed-1234 logs, after "step 10 completed" and after the neighbor's start; the `0.0` is a time column that reads 0.0 on every line). A windowed run varies from run to run:
  of the three windowed runs of the change (this record's two and one review rerun) two gave 433 and one 434, and main's two gave 434. Headless, `main` and the change print identical lines (two runs each here), and the placement fingerprint is identical on both over five seeds, so no placement moved.

## Limits

One machine: the fanless MacBook Air of the other records (`Mac14,2`, Apple M2, 8 cores, 16 GiB), Godot 4.7.2-stable, OpenGL compatibility renderer over Metal, a 1280x720 window. `tools/machine-quiet.py`
beside each run (`*.machine-before.json`, `*.machine-after.json`): the load per core before a run was 0.24 to 0.38, `quiet` (the tool's line, 0.25 per core) true for two of the twelve; nothing
of another agent's was windowed, and the rounds alternate which checkout runs first. Two runs a pair, so a spread is not claimed: the 1234 round 2 frame of the change (45.0 ms) has a resistance bucket
of 21.6 ms like its pair (21.4), and the rest of the frame is the swap wait the other records name. The route is the dev route rig's walk (`--route mark,task,calm,home --invincible`),
not a person's play. A day's neighbor is lapped on three seeds only; a played campaign touches the mark with ground shut by its own walk. The headless laps carry the cost of their own timing laps.

## Source revision and command

`main` at `6768609f0f6defa2dea789538d42a59e33cd24cb` (the base of the change), the change on branch `feature-merry-walrus-neighbor-start`. `windowed/out-<main|change>-r<round>/` are `measure.py`'s
(the earlier record's, copied unchanged) outputs: `run.sh` is the command (rounds one and two, `main` first and second), `provenance.json` and `results.json` of each; the frame records are gzipped.
Retained: the twelve frame records and machine readings and logs (the claim's evidence), the log lines compared, the analysis. Not retained: the lap patches (throwaway) and the benchmark probe.
