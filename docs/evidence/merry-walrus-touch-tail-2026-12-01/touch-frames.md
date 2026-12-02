# The mark's touch, plain and warm

One row per run: the mark's touch tick (the physics tick of `_complete_the_contact()`), the lap's own tail (end of the last physics callback to the next callback), the two draws that make most of it (a draw's time is the gap before its `draw` signal fires, in `tail-blocks-*.txt`), and the frame record's own row for that frame (`physics_tail`, `resistance` and `frame` of the frame with the most `physics_tail` plus `resistance` among those that count 4 or more `draws_other`; the records are not kept). The touch step is 5 on day 8, 9 on day 10 and 11 on day 11 (the mark's touch, a pickup); the task's own touch that follows has a tail of 0.2 to 0.7 ms in every run (`tail-blocks-plain.txt`).

## Plain (`patch_tail.py`)

| run | touch tick | tail, lap (ms) | Teach line's draw (ms) | resistance label's draw (ms) | record physics_tail (ms) | record resistance (ms) | record frame (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| 00-day8-seed4242 | 169 | 7.45 | 4.82 | 2.02 | 7.68 | 5.95 | 24.1 |
| 01-day10-seed4242 | 91 | 8.27 | 4.94 | 2.84 | 8.47 | 39.33 | 58.2 |
| 02-day11-seed4242 | 91 | 8.08 | 5.15 | 2.58 | 8.28 | 9.52 | 27.7 |
| 03-day8-seed67 | 374 | 7.48 | 4.79 | 2.01 | 7.74 | 5.42 | 19.7 |
| 04-day10-seed67 | 408 | 7.98 | 4.62 | 2.85 | 8.22 | 18.85 | 34.8 |
| 05-day11-seed67 | 406 | 8.84 | 5.75 | 2.85 | 9.08 | 10.84 | 28.4 |

## Warm (`patch_tail.py` and `patch_warm.py`: the dawn draws the mark's words and the task line once)

| run | touch tick | tail, lap (ms) | Teach line's draw (ms) | resistance label's draw (ms) | record physics_tail (ms) | record resistance (ms) | record frame (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| 00-day8-seed4242 | 170 | 0.81 | 0.14 | 0.05 | 1.04 | 5.64 | 16.9 |
| 01-day10-seed4242 | 91 | 0.73 | 0.25 | 0.06 | 0.96 | 41.20 | 53.6 |
| 02-day11-seed4242 | 92 | 0.45 | 0.11 | 0.04 | 0.63 | 8.96 | 19.3 |
| 03-day8-seed67 | 375 | 1.03 | 0.16 | 0.06 | 1.38 | 7.27 | 18.7 |
| 04-day10-seed67 | 409 | 0.79 | 0.13 | 0.06 | 1.05 | 21.00 | 30.2 |
| 05-day11-seed67 | 405 | 0.44 | 0.16 | 0.06 | 0.67 | 10.12 | 19.1 |

The warm runs' `[WARM]` lines (the dawn's own cost, windowed): 7.79, 8.86, 8.63, 8.63, 9.04 and 9.26 ms in the table's order, in `tail-blocks-warm.txt`; 1.3 ms headless.
