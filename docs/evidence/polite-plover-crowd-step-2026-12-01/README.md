# The crowd's step made cheaper: main against head

Evidence for the polite-plover entry's build (the crowd's step on the full-crowd days). Records and
tables of two measurements of one change, `ClearGround` and its small cuts (`tools/decisions.sh
polite-plover`).

**Claim.** The agents' own steps cost about a quarter less (24 to 28 percent on every day measured)
with every agent where it was on every tick; in the game's own windowed run the crowd bucket of a tick
frame is 10 to 13 percent lower on days 1 and 3, and the counts of frames over 16.7 and 25 ms do not
show a change that is larger than the run-to-run spread.

**Limits.** One machine, a fanless MacBook Air (Apple M2, arm64, macOS, Godot 4.7.2-stable), never
quiet by `tools/machine-quiet.py`'s line (0.25 load per core): the windowed runs read 0.41 to 0.67 per
core before the run (other agents' engines, headless, beside them; none windowed), so no run is a
quiet one and the load is stated beside every run in the tables. The route is the dev route rig's walk
of the day (`--route mark,task,calm,home`) with `--invincible`, 43 to 50 s of day time, not a
person's play; the headless probe is not a frame. Four runs per revision and day, one seed (4242): the
spread between two runs of one revision and day is larger than the change in the frame counts (day 1
main: 3.3, 0.8, 0.8 and 1.6 percent of frames over 16.7 ms), so only the crowd bucket is read as a
change, and it is a smaller one than the step's because the bucket also holds the traffic's and the
doors' own work, which this change does not touch. GPU time is not measured.

**Source revisions.** main is `bf50370182f23575786298056a5489307ff5d4e5` (origin/main when measured),
head is `16cf4919fa38dfd14655cb86818c16a987041e16` (the PR's first code revision after review; a
detached clean checkout each, tracked changes empty in every `provenance.json`). Later commits on the
PR change a doc and this folder only.

## The agents' step, headless, with the chain (`headless-step.md`)

`step_probe.gd` starts the seed's city on the day, a crowd of fixed seed with the day's gates, walks a
player rig down from the doorstep and then at the nearest walker, and times `Crowd._step_the_agents()`
over 600 ticks after 90 of warmup, chaining a SHA-256 over every agent's position and speed after every
tick. The same file runs on both checkouts; the chains are equal on all 15 seed and day pairs, so no
agent moved differently on any of 690 ticks. Run on the two checkouts one after the other, load 3 to 4
per core (so read the ratio, not the milliseconds).

| seed | day | agents | main step us per tick | head step us per tick | change | chain over every agent every tick |
|---:|---:|---:|---:|---:|---:|---|
| 478156010 | 1 | 234 | 3082 | 2256 | -27% | identical (3422727fbd46) |
| 478156010 | 3 | 234 | 3154 | 2333 | -26% | identical (6c4e396f253c) |
| 478156010 | 9 | 50 | 710 | 538 | -24% | identical (b5640f3ffe5e) |
| 478156010 | 12 | 86 | 1217 | 905 | -26% | identical (db0b3b7dc65e) |
| 478156010 | 14 | 86 | 1189 | 891 | -25% | identical (1fb7fd9bb0d9) |
| 4242 | 1 | 234 | 3160 | 2322 | -27% | identical (7dd4f0debfcf) |
| 4242 | 3 | 234 | 3180 | 2308 | -27% | identical (9d8a32f40763) |
| 4242 | 9 | 50 | 722 | 522 | -28% | identical (17983973998e) |
| 4242 | 12 | 86 | 1207 | 889 | -26% | identical (2ac9ba80f446) |
| 4242 | 14 | 86 | 1223 | 905 | -26% | identical (40f698b51d62) |
| 7 | 1 | 234 | 3104 | 2246 | -28% | identical (b0b63243f45d) |
| 7 | 3 | 234 | 3276 | 2411 | -26% | identical (81bdf3d5c5bf) |
| 7 | 9 | 50 | 708 | 531 | -25% | identical (2714681ec3e5) |
| 7 | 12 | 86 | 1220 | 883 | -28% | identical (37ee593ad08b) |
| 7 | 14 | 86 | 1212 | 929 | -23% | identical (658732d1f824) |

## The windowed whole days (`runs/`, `summarize.py`)

`measure.py` of `docs/evidence/polite-plover-slow-frames-2026-12-01/` (the harness that folder
documents; it launches one engine at a time, windowed, with no `--always-on-top` and no raised window,
and `ps` showed no other windowed Godot before the first run and none seen during any run:
`other_windowed_seen` is false in every `results.json`), one invocation per run, main and head
alternating in an order that swaps in every round (main, head, main, head, head, main, head, main, then
the same swapped again), each as `--root CHECKOUT --output NEW_DIR --mode windowed --plan DAY:4242
--repeats 1`: `--seed 4242 --day D --route mark,task,calm,home --invincible --no-title
--no-focus-pause --no-save --frame-record --player-view --after 300`. `tools/machine-quiet.py --record`
reads the machine before and after every run (`*.machine-before.json`, `*.machine-after.json`). No run
was rejected. A frame's length leaves out the rig's own planning, and a frame of the rig's 30 ms or more
and the three after it are left out of every count; the crowd columns are over the frames that ran
exactly one physics tick.

| run | frames | tick frames | agents | crowd mean ms | median | p95 | over 16.7 ms % | over 25 ms % | load per core before, after |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| 00-main-day1 | 3866 | 1130 | 220 | 5.13 | 5.37 | 6.20 | 3.3 | 0.1 | 0.538, 0.565 |
| 01-head-day1 | 3811 | 1129 | 220 | 4.41 | 4.63 | 5.26 | 6.2 | 3.4 | 0.54, 0.611 |
| 02-main-day3 | 4030 | 1352 | 234 | 6.04 | 6.00 | 6.85 | 4.3 | 0.1 | 0.611, 0.618 |
| 03-head-day3 | 4266 | 1350 | 234 | 5.29 | 5.26 | 6.06 | 3.4 | 0.0 | 0.618, 0.667 |
| 04-head-day1 | 3776 | 1129 | 220 | 4.42 | 4.61 | 5.51 | 7.4 | 2.1 | 0.667, 0.618 |
| 05-main-day1 | 4406 | 1130 | 220 | 4.43 | 4.59 | 5.40 | 0.8 | 0.3 | 0.618, 0.547 |
| 06-head-day3 | 5198 | 1353 | 234 | 4.43 | 4.39 | 5.04 | 1.2 | 0.2 | 0.547, 0.507 |
| 07-main-day3 | 4684 | 1353 | 234 | 5.13 | 5.08 | 5.82 | 4.8 | 2.0 | 0.506, 0.519 |
| 08-main-day1 | 4399 | 1132 | 220 | 4.39 | 4.57 | 5.37 | 0.8 | 0.4 | 0.497, 0.564 |
| 09-head-day1 | 4345 | 1130 | 220 | 3.94 | 4.10 | 5.12 | 1.2 | 0.0 | 0.564, 0.48 |
| 10-head-day3 | 4942 | 1351 | 234 | 4.56 | 4.50 | 5.28 | 2.7 | 0.9 | 0.48, 0.483 |
| 11-main-day3 | 4775 | 1353 | 234 | 5.15 | 5.11 | 5.86 | 3.8 | 1.0 | 0.483, 0.407 |
| 12-head-day1 | 4394 | 1130 | 220 | 3.81 | 4.00 | 4.70 | 1.0 | 0.5 | 0.407, 0.441 |
| 13-main-day1 | 4311 | 1130 | 220 | 4.50 | 4.71 | 5.48 | 1.6 | 1.0 | 0.441, 0.477 |
| 14-main-day3 | 4828 | 1351 | 234 | 5.22 | 5.19 | 5.93 | 3.5 | 0.1 | 0.477, 0.559 |
| 15-head-day3 | 5009 | 1353 | 234 | 4.56 | 4.50 | 5.21 | 2.0 | 0.5 | 0.559, 0.456 |

| day | revision | runs | crowd mean ms (tick frames) | crowd median ms | over 16.7 ms % | over 25 ms % | mean load per core before |
|---|---|---:|---:|---:|---:|---:|---:|
| 1 | main | 4 | 4.61 | 4.81 | 1.6 | 0.4 | 0.52 |
| 1 | head | 4 | 4.14 | 4.34 | 3.9 | 1.5 | 0.54 |
| 3 | main | 4 | 5.39 | 5.35 | 4.1 | 0.8 | 0.52 |
| 3 | head | 4 | 4.71 | 4.66 | 2.3 | 0.4 | 0.55 |
**Retained:** per run, the frame record (`.record.json.gz`), the two machine readings and the harness's
`results.json` and `provenance.json`: the whole of what the tables are computed from, 2.5 MB in 84
files. The runs' logs are not kept (nothing in them but the record's path and the exit status).
`python3 summarize.py` prints the tables from `runs/`.

**Rerun.** Two checkouts at the two revisions (`git fetch origin refs/pull/1897/head`, then
`tools/agent-setup.sh --detach <sha> <name>`), then `measure.py` as above with a fresh output
directory per run, and `step_probe.gd` copied to each checkout's `tests/probes/`.
