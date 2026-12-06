# brisk-marmot measure, 2026-12-06

What this folder shows: the measurements of design step 13 of the brisk-marmot design ("the take", the unmarked van that comes for her or takes a passer-by), each taken on the tree before the vans and on main with them, with their figures read against the design's bars. The figures are probe output (`tests/probes/*.gd`, run headless with `./tools/test.sh probes/<file>.gd`), not play: a rig walks, the game's own code runs, and nobody looks at a screen. They say what the rig meets, not how the game feels.

## Revisions

- **Before the vans:** `e1794a69f`, the merge before #2024 (a detached worktree with the probes copied in).
- **Main with the vans:** `927515222` (#2035), plus this branch's probe changes and the `RouteRig` change below. The tick, the matched escape runs and `tuned/` were taken on this branch's head after the van peak was set to 9.5 (the commit that follows this folder's first one); `main/van-cost.txt` was re-taken with the peak put back to 12.0 (main's own) so the two sides of that probe use one probe.
- **Extra trees, for the escape only**, because #2019 (the fuller escape, merged between the two) also changes the escape: `no2019` is main with #2019 taken out by `git apply -R` of its diff (`escape/no2019.patch`), and `noflee` is main with the `RouteRig` as it stood before this branch (it does not run from a raised hand). The earlier 24-seed walks (`escape/*-walks.txt`) were taken on the rig of their day, the baseline's on the oldest; they are not matched to each other.
- **The matched runs** (`escape/matched-*`): one tree, the same dawn plan with and without the unmarked vans (`escape/no-vans.patch`, a measurement-only switch that is never in the branch), this branch's rig, 96 seeds, both exits, on this branch's head (main's tree, with #2019). The same run on the tree with #2019 taken out, where the rig wins 15 to 18 of 48, is the one that could show the vans' share of the drop; it was started and stopped, and is not made.

## Layout

- `main/` and `baseline/`: the retained probe lines of each side, trimmed to the lines the probe prints for a reading (boot noise dropped).
  - `passers-by.txt`, `van-stops.txt`, `hand-walk.txt`, `van-cost.txt`, `van-siting.txt` (main only; the baseline has no vans to measure).
  - `route-mix.txt`, `placement-rows.txt`, `placement-cells.txt`, `walk-rows.txt`, `round-yak.txt`, `row-kinds.txt`, `tick.txt` (both sides).
- `escape/`: `escape_winnable.gd`'s plans and walks (24 seeds, both exits) for the baseline, main, `no2019` and `noflee`; the matched run `matched-summary.txt`, `matched-walks.txt` and `traces/` (the run logs of the walks that differ); the patches `no-vans.patch` and `no2019.patch`.
- `tuned/`: `van-cost.txt`, `passers-by.txt` and `hand-walk.txt` at the van peak of 9.5 (the value this branch sets), beside `main/`'s at 12.0.
- `tick-rerun-4242-d1.txt`: seed 4242's day 1 street sweep rerun alone, three runs a tree (the 28685 us worst tick of the first full sweep does not reproduce).
- `van-pacing.txt`: the most vans live, stopped and men out at once per van day under the director's own pacing.
- `van-in-view/`: the tick with an unmarked van in her view, and the vans and men live at once (`summary.txt` first; the files are the sweeps' reports without their per-tick arrays).
- `tick-summary.txt`: the tick figures of `main/tick.txt` and `baseline/tick.txt` side by side, and the worst tick of the street sweeps read by system.
- `summary-tables.txt`: the comparisons computed from the files above (placed per city-day by row and act, by cell, live and on screen at once, met on a route, the route mix, the tick, section 11.3).

## Commands

```
tools/test.sh probes/brisk_marmot_passers_by.gd      # stop share, takes, the watched take
tools/test.sh probes/brisk_marmot_van_stops.gd       # where the van that comes for her stops (escape_van())
tools/test.sh probes/brisk_marmot_hand_walk.gd       # the walking test, 352 walks a street
tools/test.sh probes/brisk_marmot_van_cost.gd        # a drive-by against a patrol car; the watched take
tools/test.sh probes/brisk_marmot_van_siting.gd      # the director's turn that sites the van, against the convoy's (5.36 ms median against 5.35 ms)
tools/test.sh probes/olive_badger_route_mix.gd       # how often a van is met
tools/test.sh probes/placement_rows.gd probes/placement_cells.gd probes/walk_rows.gd probes/round_yak_route_difficulty.gd
tools/test.sh probes/brisk_marmot_van_pacing.gd      # vans live, stopped and men out at once, nothing forced (about 25 minutes)
tools/test.sh probes/m159_tick_sweep_events_cost.gd  # the tick (TICK_SWEEP_SEEDS/DAYS/WALKS narrow it; TICK_SWEEP_SPOT=1 starts her beside a carriageway, TICK_SWEEP_VANS=1 sends vans into her view, TICK_SWEEP_FORCE=abduction asks the director for one)
tools/test.sh probes/escape_winnable.gd              # the escape, 24 seeds, both exits (ESCAPE_WINNABLE_SEEDS, ESCAPE_WINNABLE_KEEP name seeds and a folder for the run logs)
```

## The escape

The design's bar is "no fewer walks won for any cause but the van's man". **On main's tree it is met**: the matched run (one tree, the same dawn plan with and without the vans, 96 seeds, both exits, `escape/matched-summary.txt`) has the vans changing no outcome, 9 of 192 walks won on each side, the same nine. Its limit is the floor: the rig wins so few walks that it could not show a small share.

**A separate defect, which this folder does not own**: the escape's winnability since #2019 (the fuller escape). The rig wins 2 of 48 walks on main against 18 of 48 on the tree before the vans, and 15 of 48 on main with #2019 taken out (`escape/main-walks.txt`, `base-walks.txt`, `no2019-walks.txt`, three rigs; the baseline's is the oldest). The orchestrator files it.

## Limits

- The escape rig (`RouteRig`) did not run from a raised hand; it does now, along the street and away from him (this branch, `src/dev/route_rig.gd`). The matched runs and `tuned/` use the new rig; the baseline's and `noflee`'s older walks do not, and no claim here compares an old-rig walk with a new-rig one.
- The rig never lures or slips a checkpoint guard, so its win count is a floor of what a person manages, not an estimate of it. On main it wins 9 of 192 walks, with the vans and without them alike (`escape/matched-summary.txt`), so on that tree it cannot show a share for the vans in the escape.
- `tick.txt`: the probe's split step now mirrors the real `EventManager._tick_the_events()` and its chain check passes on both sides (36 checks, 0 failures; the earlier probe's split did not do everything the real tick does). The per-tick arrays of the JSON lines are dropped (their length is kept).
- **The tick with a van in her view was not measured in `main/tick.txt` or `baseline/tick.txt`**: every sweep on main counts 0 ticks with an unmarked van live and 0 with one in her view, so "no worse" there does not cover a van in view. It is measured in `van-in-view/` (stress, not the director's pacing; read `van-in-view/summary.txt`): where a van was in her view the median tick is 0.8 ms against 0.65 to 0.69 ms on the other ticks of the same sweeps, and its worst tick 1.5 ms (the other sweep's 6.6 ms is a spike its van-less twin has too). **"At most one van and one man at a time" is measured under the director's own pacing in `van-pacing.txt`** (nothing forced; `brisk_marmot_van_pacing.gd`, the 18 cities and longest routes `walk_rows.gd` walks, days 8, 10, 12 and 14, the game's stack each tick): never more than one van stopped and never more than one man out, on any day; vans live at once 1 on days 10, 12 and 14 and 2 on day 8, on one city only (seed 90613, 169 of 140906 ticks), the second van driving. The design's check, on `PassersBy.nearest()`, holds. The `van-in-view/` stress (a van sent every five seconds whatever the director would) put 4 live, 3 stopped and 2 men out at once, which is the stress's, not the pacing's.
- **Seed 4242's day 1 street sweep**: the first full sweep read a worst tick of 28685 us (a median of three repetitions, so two of three were that slow) on a day with no vans; the sweep rerun alone, nine repetitions a tree (`tick-rerun-4242-d1.txt`), reads 912 to 2285 us on main and 901 to 1371 us on the baseline, with the slow tick at a different place each time in the first sweep (ticks 28, 272, 115, in the events step, 2.3 to 63.9 ms): it does not reproduce, and a cost that moves between identical runs is the machine, not a system of the game. It is reported, not explained beyond that.
- Timings are one machine's, read with the machine's load not controlled; the tick figures are medians of three repetitions. The doubled worst tick of the street sweeps on days 9 and 14 (1.4 ms to 2.5 ms, about 1 ms more than the baseline's) is real on both seeds and is the director's owed-row step (`EventsAhead.place_what_is_owed_ahead()`, which asks `EventDirector.due()`) taking 1.4 to 1.7 ms once on tick 725 (day 9) and tick 470 (day 14) against 0.3 to 0.4 ms at its worst on the baseline; no van is live on those ticks (none stands in either sweep on main), so it is not a van; what in that step costs the extra millisecond is not isolated. It is one tick of about 1,400 to 2,600 and is not fixed here.
- `walk-rows.txt`'s live and on-screen counts (`WX`) are placed plans within the stream radius of her, spent ones included, at their dawn place, not live instances (a mobile row is put where it was placed); both sides count the same way, so the change between them stands. `placement-rows.txt`, `walk-rows.txt` and `round-yak.txt` are 18-city (placement, walk) and 10-city samples; a per-day count under 60 has no measured noise floor (`summary-tables.txt` names which rows).
- `m159_tick_sweep_events_cost.gd`'s 12 earlier check failures (9 on both sides, 3 only on main, the first at seed 478156010 day 14) came from the split step leaving out part of the real tick; a bisect that added the real tick's systems to the split one at a time found that only the unit draw (`EventsAhead.draw_what_comes_near()`) fixes all twelve.

## Revisions of this folder

The figures in `tuned/` and `main/van-cost.txt` supersede an earlier take that read the drive-by bar gross (what a pass lands, before the walking decay) and found the van at 12.0 inside it; the net reading (what `docs/COSTS.md` prices) fails at 12.0 and holds at 9.5 (`tuned/van-cost.txt`).
