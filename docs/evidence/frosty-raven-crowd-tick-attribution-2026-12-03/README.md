# frosty-raven: the crowd tick's extra cost, attributed to the refactor's steps

Source revisions are in `trees.json` (main at 531d62f71 is `t12`; the probe of each tree is that tree's own). Measured 2026-12-03 on an Apple M2 (8 cores), Godot 4.7.2, headless, with `tools/test.sh probes/m159_crowd_tick_cost.gd`.
The reading and what it leaves open are in the record `tools/decisions.sh frosty-raven`.

## What was measured

The probe times `Crowd._physics_process` per 30 Hz tick over 36 cases (days 1, 9 and 14 by seeds, walks and repetitions), takes
each case's median and reports the mean over the cases: microseconds a tick. Whole mode sums every column; on trees before the
crowd stepped on the physics tick the agents were timed apart from the tick, and whole mode sums the two. Split mode gives the
parts (agents, signals, pockets, resolve, keep_room, index, claims, give_way, gates, doors, player). The probe also carries a
chain, a SHA-256 over the agents' positions, so equal chains mean equal behaviour.

Thirteen trees (`trees.json`: id, label, commit; `ta` to `td` are bisecting trees between two of the others) were run in
batches of two started together, each pair adjacent on the ladder, the order alternating between rounds. A step's cost is the
later tree's time minus the earlier tree's time in the same batch, and the figure of a step is the median over its batches
(three where the step has three). Rounds 0 to 12 are the ladder, rounds 13 to 15 diagnostic `dx` beside main and rounds 16 to 18
diagnostic `dy` beside main (see below).

## Result

Paired medians, microseconds a tick, from `summary_output.txt` (tables T2 and T2b):

| Step | Cost | Where it shows |
|---|---|---|
| world passability (#817 one blocked record and one navigator, #835 one WorldMap) | +94, +57 (155) | agents |
| one mover, two strategies (#847) and the LaneMover base (#856) | -13, +37 (24) | agents |
| GiveWay shared (#888) | +30 | agents, give_way |
| crowd on the physics tick, drawn interpolated (#890) | -5 | none |
| propose, check, commit (#891) | +12 | agents |
| yield to event figures (#895) | +104 | agents |
| constants moved out of Tuning, city area through methods | 0, +11 | agents |
| field reads begin, up to the commit before the lane interface | +110 | agents, player |
| narrow lane interface (#1261) | +191 | agents, doors +34 |
| strategies ask through the lane (#1336) | +133 | agents, resolve +24, player +28 |
| step 4b | +18 | |
| **sum, v0.29.0 to the commit after step 4b** | **+777** | |
| the lag cuts, step 4b to main | -616 | agents |
| **main against v0.29.0, measured directly in five batches** | **+143 (ratio 1.088)** | |

The mover base (#847 and #856) is 24 of the 777 (3 percent). The lane interface (#1261 and #1336) is 324 (42 percent). World
passability is 155 (20 percent), the yield to event figures 104, the field-read family 121 (not bisected finer).

Diagnostics on main, chains identical in every case (`dx` and `dy` are never proposed as changes; they bound what the interface's
call-throughs cost):

- `dx`: the lane's 22 plain getters read as the mover's own fields in the two strategies (143 sites). Saves 30, 31 and 52 us a tick (2 percent).
- `dy`: `dx` and also the lane's one-line delegations and position reads in the strategies and the crowd's own plain lane reads. Saves 82, 111 and 105 us a tick (5 percent).

So of the interface's 324 us, about 105 sit in call-throughs of those kinds and the other 220 are in the interface's remaining
calls (methods with arguments or logic) and the changes that came with it; those were not separated.

Main's tick by day, whole mode, median over all main runs (min to max; machine load moves these, so only the paired figures above
are steps): day 1 (234 agents) 3175 (2722 to 3869), day 9 (50) 930 (815 to 1124), day 14 (86) 1599 (1370 to 1917). v0.29.0:
day 1 2704 (2561 to 3643), day 9 753 (702 to 960), day 14 1296 (1214 to 1745).

## Limits

- Machine speed drifts by up to 25 percent between rounds (the same tree reads 1.6 to 2.9 ms across the runs), so only a
  difference between two trees run in the same batch is a measurement. The machine was never quiet by `tools/machine-quiet.py`'s
  bar (0.25 load per core) while other agents worked; each run's reading is in `raw/machines.json`.
- Another agent's Godot was running at the start of some batches (marked F in the summary; the number is in table T4). The batch
  script waited for none to be running before a batch began, but could not stop one starting during it. The clean and F
  readings agree where both exist.
- A step with one clean reading (t00 to ta, td to t08) has the spread of its three batches beside it; a probe run is one 36-case
  sweep, not a repetition of the tick.
- A tree named twice in one round wrote its files twice and the later batch overwrote the earlier; `summarize.py` keeps the last batch of a tree in a round.
- The tick per se: in v0.29.0 the agents stepped every drawn frame (twice a tick at 60 fps), so the per-tick figure overstates main's per-second
  crowd cost against it. The tick-carrying frame is the frame that matters for a frame budget, and that is what is measured here.
- Headless, debug build: GDScript call costs are overstated against a release build, and no windowed frame was measured.

## Rerun

```
tools/agent-setup.sh --detach <sha> fr-<id>        # per tree of trees.json (setup_trees.sh does all), then ./tools/check.sh in each
./run_batches.sh <round> <scratch dir> "t11 t12" "t00 t12"   # batches of two, started together; then compact.py and summarize.py
python3 -I compact.py <scratch dir>                 # writes results.json.gz from the logs
python3 -I summarize.py <scratch dir>               # prints T1 to T7
python3 -I summarize.py                             # reads raw/ here: reproduces summary_output.txt
python3 -I verify_compact.py <scratch dir>          # checks results.json.gz against the logs
```

The diagnostics are made from main's commit (531d62f71) by `diagnostic/inline_getters.py <tree>` (`dx`) and then
`diagnostic/inline_more.py <tree>` and `diagnostic/inline_crowd.py <tree>` (`dy`); `diagnostic_getters_read_directly.diff` and
`diagnostic_lane_calls_read_directly.diff` are their results. `runner_as_run.sh` is the script as run, with its scratch paths.

## What is kept

`raw/results.json.gz` (every case of every run, 130 runs), `raw/machines.json` (the machine readings before and after each run),
`raw/*.load` (the load and the Godot processes at each start, the exit and seconds), `raw/progress.txt` (the batches), and three
exemplar logs in `raw/exemplar-logs/`. The other runs' full logs (116 MB) are not kept; `verify_compact.py` checked the compacted file against them with no mismatch.
