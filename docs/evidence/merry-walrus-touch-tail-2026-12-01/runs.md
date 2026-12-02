# The runs

Each row is one windowed run of `measure.py` (the earlier evidence folder's, unchanged), one engine at a time, no window raised; `ps` showed no other windowed Godot before the first run and none beside any run (`other_windowed_seen` false in every row). `tools/machine-quiet.py --record` read the machine before and after each run: the load per core is the 1-minute load divided by the 8 cores, and **no run started quiet** (machine-quiet's line is 0.25 a core). The engines beside each run are other agents' headless Godot processes (2 to 5 seen during a run); the machine reading names them in the `.machine-*.json` files, which are not kept.

## plain (patch_tail.py only)

| run | started | seconds | exit | load per core before | after | memory level | other headless engines seen |
|---|---|---:|---:|---:|---:|---:|---:|
| 00-day8-seed4242 | 2026-12-01T22:38:29 | 61.3 | 0 | 0.39 | 0.477 | 1 | 2 |
| 01-day10-seed4242 | 2026-12-01T22:39:31 | 117.6 | 0 | 0.477 | 0.515 | 1 | 5 |
| 02-day11-seed4242 | 2026-12-01T22:41:29 | 68.2 | 0 | 0.515 | 0.477 | 1 | 4 |
| 03-day8-seed67 | 2026-12-01T22:42:38 | 63.8 | 0 | 0.477 | 0.495 | 1 | 3 |
| 04-day10-seed67 | 2026-12-01T22:43:42 | 61.3 | 0 | 0.495 | 0.533 | 1 | 3 |
| 05-day11-seed67 | 2026-12-01T22:44:44 | 74.8 | 0 | 0.51 | 0.546 | 1 | 3 |

## warm (patch_tail.py and patch_warm.py)

| run | started | seconds | exit | load per core before | after | memory level | other headless engines seen |
|---|---|---:|---:|---:|---:|---:|---:|
| 00-day8-seed4242 | 2026-12-01T22:46:33 | 61.3 | 0 | 0.454 | 0.53 | 1 | 4 |
| 01-day10-seed4242 | 2026-12-01T22:47:35 | 118.6 | 0 | 0.53 | 0.543 | 1 | 3 |
| 02-day11-seed4242 | 2026-12-01T22:49:34 | 68.8 | 0 | 0.57 | 0.613 | 1 | 4 |
| 03-day8-seed67 | 2026-12-01T22:50:44 | 65.5 | 0 | 0.613 | 0.672 | 1 | 2 |
| 04-day10-seed67 | 2026-12-01T22:51:50 | 62.1 | 0 | 0.672 | 0.666 | 1 | 3 |
| 05-day11-seed67 | 2026-12-01T22:52:53 | 74.6 | 0 | 0.666 | 0.543 | 1 | 3 |

Run order: the six plain runs, then the six warm runs, in the order of the table, so the load rises through the batch (0.39 to 0.67 a core); a rising load works against the warm runs, which are the faster ones.
