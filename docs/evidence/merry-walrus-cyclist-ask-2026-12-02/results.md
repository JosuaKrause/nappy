# Per-run results

Order of the 20 headless runs (`measure.sh`), the cyclist asks counted from the lap lines, and the machine reading beside each
(`tools/machine-quiet.py --record` before and after; `load/core` is its `load_per_core`, and no reading was quiet, which is 0.25 or less).

| order | day | seed | tree | round | cyclist asks | refused | refused asks, sum ms | largest ms | load/core before, after | Godot processes seen before |
|---:|---:|---:|---|---:|---:|---:|---:|---:|---|---:|
| 0 | 10 | 67 | main | 1 | 7 | 7 | 79.3 | 18.9 | 0.354, 0.332 | 1 |
| 1 | 10 | 67 | head | 1 | 7 | 7 | 1.9 | 0.5 | 0.332, 0.333 | 1 |
| 2 | 10 | 4242 | main | 1 | 11 | 11 | 59.9 | 8.7 | 0.333, 0.423 | 1 |
| 3 | 10 | 4242 | head | 1 | 11 | 11 | 3.2 | 0.6 | 0.429, 0.394 | 2 |
| 4 | 11 | 67 | main | 1 | 1 | 0 | 0.0 | 0.0 | 0.394, 0.39 | 1 |
| 5 | 11 | 67 | head | 1 | 1 | 0 | 0.0 | 0.0 | 0.39, 0.472 | 2 |
| 6 | 14 | 4242 | main | 1 | 3 | 3 | 24.3 | 10.2 | 0.472, 0.501 | 2 |
| 7 | 14 | 4242 | head | 1 | 3 | 3 | 11.2 | 8.6 | 0.501, 0.464 | 2 |
| 8 | 12 | 4242 | main | 1 | 4 | 4 | 11.7 | 3.8 | 0.464, 0.484 | 2 |
| 9 | 12 | 4242 | head | 1 | 4 | 4 | 0.7 | 0.3 | 0.484, 0.504 | 2 |
| 10 | 10 | 67 | head | 2 | 7 | 7 | 2.2 | 0.6 | 0.504, 0.499 | 2 |
| 11 | 10 | 67 | main | 2 | 7 | 7 | 82.3 | 19.4 | 0.499, 0.53 | 1 |
| 12 | 10 | 4242 | head | 2 | 11 | 11 | 3.5 | 0.7 | 0.53, 0.645 | 2 |
| 13 | 10 | 4242 | main | 2 | 11 | 11 | 66.2 | 9.5 | 0.645, 0.613 | 2 |
| 14 | 11 | 67 | head | 2 | 1 | 0 | 0.0 | 0.0 | 0.613, 0.668 | 1 |
| 15 | 11 | 67 | main | 2 | 1 | 0 | 0.0 | 0.0 | 0.668, 0.62 | 2 |
| 16 | 14 | 4242 | head | 2 | 3 | 3 | 11.6 | 8.9 | 0.62, 0.518 | 2 |
| 17 | 14 | 4242 | main | 2 | 3 | 3 | 29.0 | 12.2 | 0.518, 0.401 | 1 |
| 18 | 12 | 4242 | head | 2 | 4 | 4 | 0.7 | 0.2 | 0.401, 0.29 | 1 |
| 19 | 12 | 4242 | main | 2 | 4 | 4 | 11.6 | 3.8 | 0.29, 0.323 | 1 |

Asks that sent the cyclist (the path found; not a refusal): 04-day11-seed67-main-r1: 11.3ms@713; 05-day11-seed67-head-r1: 11.4ms@713; 14-day11-seed67-head-r2: 17.2ms@714; 15-day11-seed67-main-r2: 13.5ms@714.
