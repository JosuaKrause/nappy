# brisk-marmot measure, 2026-12-06

What this folder shows: the measurements of design step 13 of the brisk-marmot design ("the take", the unmarked van that comes for her or takes a passer-by), each taken on the tree before the vans and on main with them, with their figures read against the design's bars. The figures are probe output (`tests/probes/*.gd`, run headless with `./tools/test.sh probes/<file>.gd`), not play: a rig walks, the game's own code runs, and nobody looks at a screen. They say what the rig meets, not how the game feels.

## Revisions

- **Before the vans:** `e1794a69f`, the merge before #2024 (a detached worktree with the probes copied in).
- **Main with the vans:** `927515222` (#2035), plus this branch's probe changes and the `RouteRig` change below.
- **Two extra trees, for the escape only**, because #2019 (the fuller escape, merged between the two) also changes the escape: `no2019` is main with #2019 taken out by `git apply -R` of its diff, and `noflee` is main with the `RouteRig` as it stood before this branch (it does not run from a raised hand).

## Layout

- `main/` and `baseline/`: the retained probe lines of each side, trimmed to the lines the probe prints for a reading (boot noise dropped).
  - `passers-by.txt`, `van-stops.txt`, `hand-walk.txt`, `van-cost.txt`, `van-siting.txt` (main only; the baseline has no vans to measure).
  - `route-mix.txt`, `placement-rows.txt`, `placement-cells.txt`, `walk-rows.txt`, `round-yak.txt`, `row-kinds.txt`, `tick.txt` (both sides).
- `escape/`: `escape_winnable.gd`'s plans and walks (24 seeds, both exits) for the baseline, main, `no2019` and `noflee`.
- `summary-tables.txt`: the comparisons computed from the files above (placed per city-day by row and act, by cell, live and on screen at once, met on a route, the route mix, the tick, section 11.3).

## Commands

```
tools/test.sh probes/brisk_marmot_passers_by.gd      # stop share, takes, the watched take
tools/test.sh probes/brisk_marmot_van_stops.gd       # where the van that comes for her stops (escape_van())
tools/test.sh probes/brisk_marmot_hand_walk.gd       # the walking test, 352 walks a street
tools/test.sh probes/brisk_marmot_van_cost.gd        # a drive-by against a patrol car; the watched take
tools/test.sh probes/brisk_marmot_van_siting.gd      # the dawn's time with the van handed and refused
tools/test.sh probes/olive_badger_route_mix.gd       # how often a van is met
tools/test.sh probes/placement_rows.gd probes/placement_cells.gd probes/walk_rows.gd probes/round_yak_route_difficulty.gd
tools/test.sh probes/m159_tick_sweep_events_cost.gd  # the tick
tools/test.sh probes/escape_winnable.gd              # the escape, 24 seeds, both exits
```

## Limits

- The escape rig (`RouteRig`) did not run from a raised hand; it does now (this branch, `src/dev/route_rig.gd`). Both sides' escape walks that are compared to each other were run by the same rig where stated; `noflee` is the old rig.
- The rig never lures or slips a checkpoint guard, so the escape's win count is a floor of what a person manages, not an estimate of it.
- `tick.txt`: the probe's own check "the split step changes every event, agent and meter exactly as the real one" fails on both sides (it is a stale check of the probe, not an effect of the vans). The per-tick arrays of the JSON lines are dropped (their length is kept).
- Timings are one machine's, read with the machine's load not controlled; the tick figures are medians of three repetitions.
