# Day 10's neighbor start: the units drawn along her walk (merry-walrus, the lag)

Claim: the units drawn along the neighbor's walk on day 10 (`ResistanceDirector._draw_the_ground_along()`) cost 4.5 to 5.5 ms less in the touch's physics callback with the cut, the start, her walk and every unit drawn the same. Limits: two seeds (4242, 1234), one windowed run each per slot of the order main, change, change, main, on a machine under load (0.28 to 0.48 a core, every run over the 0.25 bar, so none is "quiet"); the seed 67 walk is only lapped headless. What the cut does not take is the rules' asks, `ViewBag.come_up()` and `begin_offer()`, which are most of the 7 to 8 ms left.

Source revisions: main 4d663007e (the tree `neighbor-units-main`), change 3f359cb3f (feature-merry-walrus-neighbor-units before the merge of main 6b44cefeb, which changes no file the cut touches). Each `windowed/<n>-main|change/provenance.json` records the revision, the command and the Godot.

## Footprint

All of this folder is committed: `README.md`, `analyze.py`, `measure.py` (the rig's driver, a copy of the one in `docs/evidence/merry-walrus-poster-siting-2026-12-02/`), `analysis.txt` (analyze.py's output over the four sets), `placement_checksums.txt`, `laps/` (the throwaway timing's output, four files), `run-log-lines/` (the `contact`, `roll` and `ahead` lines of each run, eight files) and `windowed/` (4 sets, each with two runs' frame records `*.record.json.gz`, the run logs, `machine-before.json` and `machine-after.json` from `tools/machine-quiet.py`, `results.json`, `provenance.json`; 2.3 MB). The throwaway timing that made `laps/` is not committed.

## Measured (windowed `--route mark,task,calm,home` walks of day 10, 80 s, main, change, change, main)

The touch is the frame with the largest `resistance` bucket after the first 60 frames of the record (the day's first frames hold the start's own work). Every bucket of the record, the rig's included, is in `analysis.txt`; the rig bucket is 0.0 ms at these touches and the buckets sum to the frame within 0.1 ms.

| seed | slot | resistance at the touch | events | frame at the touch | day 10 "started in" | load a core before |
|---|---|---:|---:|---:|---:|---:|
| 4242 | 1 main | 19.4 ms | 1.8 | 29.6 | 1393 ms | 0.28 |
| 4242 | 2 change | 14.6 | 1.9 | 23.7 | 1348 | 0.34 |
| 4242 | 3 change | 14.3 | 1.8 | 23.0 | 1342 | 0.34 |
| 4242 | 4 main | 19.8 | 1.9 | 30.2 | 1404 | 0.39 |
| 1234 | 1 main | 20.4 | 1.6 | 28.8 | 1433 | 0.48 |
| 1234 | 2 change | 15.9 | 1.6 | 23.9 | 1330 | 0.38 |
| 1234 | 3 change | 16.2 | 1.9 | 25.7 | 1339 | 0.34 |
| 1234 | 4 main | 20.4 | 1.5 | 28.2 | 1415 | 0.42 |

The other buckets at the touch are 0.0 to 2.5 ms each on both trees (`analysis.txt`). The dawn is no dearer with the change: the day's start is 40 to 100 ms shorter, since the same weights are read once there too (seed 1234 1433 and 1415 on main, 1330 and 1339 on the change; the spread of a start is not known from four runs).

Headless laps (throwaway timing of `_draw_the_ground_along()` per pass; `laps/` has the units' pieces on both trees: weights, `come_up`, `begin_offer`, the rules' `advance`):

| seed | pass 0 (draws), main | pass 0, change | pass 1 (nothing left to draw), main | pass 1, change |
|---|---:|---:|---:|---:|
| 4242 | 12.2 to 15.0 ms | 7.9 to 9.7 | 0.7 to 0.8 | 0.21 to 0.25 |
| 1234 | 8.9 to 9.8 | 6.3 to 6.8 | 0.9 | 0.26 to 0.28 |
| 67 | 0.8 | 0.3 | 0.7 | 0.26 |

## Placement kept

`placement_checksums.txt`: the three placement probes print the same lines on main and on the change; the file says which prefix of each probe's output was hashed (`^DP `, `^UF`, `^FP`), by which command, and the counts and hashes. The run logs' `contact`, `roll` and `ahead` lines (`run-log-lines/`) are the same in all four runs of a seed: 15 lines on seed 4242 (sha256 a54356906c31...) and 16 on seed 1234 (093a82c8dd80...); the walker's moment still differs by a few ticks (the touch is at tick 274 to 282 on seed 4242), which the lines do not carry.

## Rerun from a fresh checkout

```sh
git worktree add /tmp/nu-main 4d663007e && git worktree add /tmp/nu-change 3f359cb3f
for t in main change; do (cd /tmp/nu-$t && godot --headless --import); done
# one Godot at a time, on a machine with no other windowed Godot; tools/machine-quiet.py beside each run
python3 measure.py --root /tmp/nu-main   --output out/1-main   --mode windowed --plan 10:4242 10:1234 --repeats 1 --after 80
python3 measure.py --root /tmp/nu-change --output out/2-change --mode windowed --plan 10:4242 10:1234 --repeats 1 --after 80
python3 measure.py --root /tmp/nu-change --output out/3-change --mode windowed --plan 10:4242 10:1234 --repeats 1 --after 80
python3 measure.py --root /tmp/nu-main   --output out/4-main   --mode windowed --plan 10:4242 10:1234 --repeats 1 --after 80
python3 analyze.py out/1-main out/2-change out/3-change out/4-main
# placement: (cd /tmp/nu-<tree> && tools/test.sh probes/<probe>.gd) on both trees, then diff the DP, UF and FP lines
```
