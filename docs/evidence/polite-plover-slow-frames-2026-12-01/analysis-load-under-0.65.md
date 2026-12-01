### Per run

| run | frames | ticks | p50 | p95 | p99 | worst | slow | slow % | raw slow | rig ms in run | load/core before | after |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| batch2 windowed-day1-seed1234-r1 | 5871 | 1582 | 9.49 | 12.81 | 20.50 | 61.58 | 40 | 0.7 | 42 | 375 | 0.512 | 0.511 |
| batch2 windowed-day3-seed1234-r1 | 6450 | 1744 | 9.79 | 13.05 | 20.52 | 70.81 | 35 | 0.5 | 42 | 560 | 0.511 | 0.48 |
| batch2 windowed-day8-seed1234-r1 | 5714 | 1475 | 8.35 | 12.03 | 13.16 | 49.33 | 9 | 0.2 | 27 | 741 | 0.48 | 0.501 |
| batch2 windowed-day12-seed1234-r1 | 11555 | 2949 | 8.33 | 11.87 | 12.38 | 59.62 | 5 | 0.0 | 16 | 1177 | 0.501 | 0.471 |
| batch2 windowed-day14-seed1234-r1 | 4805 | 1232 | 8.35 | 11.94 | 12.49 | 45.35 | 4 | 0.1 | 8 | 408 | 0.471 | 0.428 |
| batch2 windowed-day3-seed1234-r2 | 6004 | 1744 | 10.68 | 16.60 | 20.86 | 72.81 | 45 | 0.7 | 52 | 593 | 0.428 | 0.527 |
| batch2 windowed-day8-seed1234-r2 | 5503 | 1475 | 8.52 | 12.41 | 16.67 | 53.93 | 12 | 0.2 | 22 | 846 | 0.527 | 0.636 |
| batch3 windowed-day1-seed4242-r1 | 3443 | 1140 | 11.83 | 17.34 | 28.27 | 87.66 | 48 | 1.4 | 51 | 435 | 0.565 | 0.649 |
| batch3 windowed-day3-seed67-r1 | 4084 | 1434 | 12.16 | 17.23 | 28.89 | 105.72 | 63 | 1.5 | 70 | 626 | 0.645 | 0.615 |

53429 frames in 9 runs; 224 are the rig's own or the three after one of its long frames, of which 9 would count as slow, and are left out below.

### What is inside the slow frames (all runs, the day's first second left out)

238 slow frames of 52569 (0.5 percent); 235 of them ran a physics tick.

| bucket | mean ms in a slow frame | ordinary tick frame of its day (mean of the day medians) | mean excess ms | share of the excess | slow frames it is the largest excess of |
|---|---:|---:|---:|---:|---:|
| render | 17.86 | 2.01 | 15.85 | 92% | 231 |
| events | 2.02 | 1.61 | 0.41 | 2% | 3 |
| crowd | 4.92 | 4.67 | 0.25 | 1% |  |
| unit_draw | 0.22 | 0.00 | 0.22 | 1% | 2 |
| scenery | 0.16 | 0.00 | 0.16 | 1% |  |
| resistance | 0.13 | 0.01 | 0.13 | 1% | 2 |
| physics_tail | 0.23 | 0.15 | 0.09 | 1% |  |
| rig | 0.07 | 0.01 | 0.06 | dev only |  |
| draw | 0.29 | 0.23 | 0.06 | 0% |  |
| process_rest | 0.63 | 0.62 | 0.01 | 0% |  |
| wait | 0.03 | 0.03 | 0.01 | 0% |  |
| influence | 0.02 | 0.02 | -0.00 | -0% |  |
| physics_rest | 0.50 | 0.51 | -0.00 | -0% |  |
| cues | 1.55 | 1.58 | -0.03 | -0% |  |

### The day's first second (30 ticks) on its own

14 slow frames of 636 (2.2 percent); 12 of them ran a physics tick.

| bucket | mean ms in a slow frame | ordinary tick frame of its day (mean of the day medians) | mean excess ms | share of the excess | slow frames it is the largest excess of |
|---|---:|---:|---:|---:|---:|
| crowd | 26.82 | 4.06 | 22.75 | 60% | 8 |
| render | 8.22 | 2.49 | 5.74 | 15% | 4 |
| wait | 4.05 | 0.03 | 4.03 | 11% | 2 |
| events | 4.89 | 1.44 | 3.44 | 9% |  |
| physics_rest | 1.78 | 0.45 | 1.33 | 3% |  |
| physics_tail | 0.68 | 0.13 | 0.56 | 1% |  |
| scenery | 0.23 | 0.00 | 0.23 | 1% |  |
| unit_draw | 0.16 | 0.00 | 0.16 | 0% |  |
| influence | 0.08 | 0.02 | 0.06 | 0% |  |
| process_rest | 0.66 | 0.61 | 0.05 | 0% |  |
| resistance | 0.02 | 0.01 | 0.02 | 0% |  |
| rig | 0.02 | 0.01 | 0.01 | dev only |  |
| draw | 0.15 | 0.20 | -0.05 | -0% |  |
| cues | 1.10 | 1.46 | -0.37 | -1% |  |

### A tick frame by day (after the day's first second)

Median per bucket over the tick frames of a day, in ms; `>25` is the share of tick frames that are slow, and `no-tick >25` the share of the frames with no tick.

| day | agents | live events | tick frames | whole | crowd | events | cues | render | draw | scenery | process_rest | physics_rest | >25 | no-tick >25 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 234 | 40 | 2647 | 12.00 | 4.75 | 1.79 | 1.65 | 2.04 | 0.14 | 0.00 | 0.66 | 0.59 | 3.1% | 0.0% |
| 3 | 234 | 36 | 4762 | 12.27 | 5.22 | 1.50 | 1.61 | 1.89 | 0.28 | 0.00 | 0.58 | 0.49 | 2.8% | 0.0% |
| 8 | 50 | 43 | 2849 | 10.73 | 1.43 | 1.89 | 1.33 | 2.50 | 0.39 | 0.00 | 0.68 | 0.37 | 0.6% | 0.0% |
| 12 | 86 | 41 | 2893 | 8.44 | 2.41 | 1.59 | 0.78 | 2.00 | 0.20 | 0.00 | 0.54 | 0.38 | 0.1% | 0.0% |
| 14 | 86 | 36 | 1191 | 8.34 | 2.34 | 1.48 | 0.92 | 1.97 | 0.25 | 0.00 | 0.55 | 0.36 | 0.2% | 0.0% |

### Where the time goes: mean ms a frame, every frame, by day

| day | frames | whole | crowd | events | cues | render | draw | process_rest | physics_rest | physics_tail | scenery | unit_draw | resistance | influence |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 9144 | 9.59 | 1.46 (15%) | 0.68 (7%) | 1.32 (14%) | 4.98 (52%) | 0.14 (1%) | 0.67 (7%) | 0.18 (2%) | 0.05 (1%) | 0.04 (0%) | 0.02 (0%) | 0.00 (0%) | 0.01 (0%) |
| 3 | 16239 | 9.74 | 1.61 (17%) | 0.59 (6%) | 1.27 (13%) | 5.17 (53%) | 0.22 (2%) | 0.58 (6%) | 0.15 (2%) | 0.05 (1%) | 0.05 (0%) | 0.01 (0%) | 0.00 (0%) | 0.01 (0%) |
| 8 | 11019 | 8.56 | 0.38 (4%) | 0.71 (8%) | 0.87 (10%) | 5.35 (62%) | 0.29 (3%) | 0.68 (8%) | 0.10 (1%) | 0.04 (1%) | 0.07 (1%) | 0.01 (0%) | 0.00 (0%) | 0.01 (0%) |
| 12 | 11454 | 8.37 | 0.62 (7%) | 0.59 (7%) | 0.58 (7%) | 5.51 (66%) | 0.16 (2%) | 0.54 (6%) | 0.10 (1%) | 0.04 (0%) | 0.19 (2%) | 0.01 (0%) | 0.01 (0%) | 0.01 (0%) |
| 14 | 4713 | 8.39 | 0.60 (7%) | 0.57 (7%) | 0.66 (8%) | 5.57 (66%) | 0.21 (3%) | 0.54 (6%) | 0.10 (1%) | 0.04 (0%) | 0.06 (1%) | 0.02 (0%) | 0.00 (0%) | 0.01 (0%) |

### What a bucket 20 percent cheaper would buy

Slow frames now (pooled): 238. Each cell is the slow frames left after the bucket is 20 percent cheaper in every frame, and the share removed.

| bucket | pooled | day 1 | day 3 | day 8 | day 12 | day 14 |
|---|---:|---:|---:|---:|---:|---:|
| crowd | 234 (-2%) | 80 (-1%) | 134 (-0%) | 16 (-11%) | 3 (-0%) | 1 (-50%) |
| events | 235 (-1%) | 81 (-0%) | 134 (-0%) | 16 (-11%) | 3 (-0%) | 1 (-50%) |
| cues | 236 (-1%) | 81 (-0%) | 134 (-0%) | 16 (-11%) | 3 (-0%) | 2 (-0%) |
| render | 82 (-66%) | 22 (-73%) | 55 (-59%) | 3 (-83%) | 2 (-33%) | 0 (-100%) |
| draw | 236 (-1%) | 81 (-0%) | 134 (-0%) | 16 (-11%) | 3 (-0%) | 2 (-0%) |
| process_rest | 236 (-1%) | 81 (-0%) | 134 (-0%) | 16 (-11%) | 3 (-0%) | 2 (-0%) |
| physics_rest | 236 (-1%) | 81 (-0%) | 134 (-0%) | 16 (-11%) | 3 (-0%) | 2 (-0%) |
| scenery | 237 (-0%) | 81 (-0%) | 134 (-0%) | 17 (-6%) | 3 (-0%) | 2 (-0%) |
| unit_draw | 237 (-0%) | 80 (-1%) | 134 (-0%) | 18 (-0%) | 3 (-0%) | 2 (-0%) |
| resistance | 237 (-0%) | 81 (-0%) | 134 (-0%) | 17 (-6%) | 3 (-0%) | 2 (-0%) |

### By day (first second left out)

| group | runs | frames | slow | slow % | worst ms | top three of the excess (ms per slow frame) |
|---|---:|---:|---:|---:|---:|---|
| day 1 | 2 | 9144 | 81 | 0.9 | 45.37 | render 15.80, unit_draw 0.56, scenery 0.10 |
| day 12 | 1 | 11454 | 3 | 0.0 | 37.26 | events 8.42, resistance 7.49, render 5.80 |
| day 14 | 1 | 4713 | 2 | 0.0 | 27.61 | render 16.84, scenery 1.22, draw 0.15 |
| day 3 | 3 | 16239 | 134 | 0.8 | 34.05 | render 16.34, crowd 0.37, scenery 0.10 |
| day 8 | 2 | 11019 | 18 | 0.2 | 53.93 | render 13.96, events 4.71, scenery 0.67 |

### By seed (first second left out)

| group | runs | frames | slow | slow % | worst ms | top three of the excess (ms per slow frame) |
|---|---:|---:|---:|---:|---:|---|
| seed 1234 | 7 | 45202 | 139 | 0.3 | 53.93 | render 15.72, events 0.70, scenery 0.22 |
| seed 4242 | 1 | 3366 | 43 | 1.3 | 45.37 | render 15.53, unit_draw 1.03, events 0.17 |
| seed 67 | 1 | 4001 | 56 | 1.4 | 34.05 | render 16.42, crowd 1.08, scenery 0.07 |

### By the machine's load (the larger of before and after the run)

| group | runs | frames | slow | slow % | worst ms | top three of the excess (ms per slow frame) |
|---|---:|---:|---:|---:|---:|---|
| load/core under 0.65 | 9 | 52569 | 238 | 0.5 | 53.93 | render 15.85, events 0.41, crowd 0.25 |

### Slow frames by the work in them

A frame's work is its length less `render` (the renderer's part, which holds the buffer swap's wait on a VSync'd window) and `wait`. A slow frame whose work is under one refresh (16.7 ms) is slow because the renderer held it (a swap that missed a refresh, a GPU or OS stall); one whose work is between one and one and a half refreshes missed the refresh by a little; more is work.

| class | slow frames | share | mean length ms | mean work ms | mean render ms | crowd | events | cues |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| work under one refresh | 231 | 97% | 28.30 | 9.93 | 18.34 | 4.98 | 1.58 | 1.56 |
| one to one and a half refreshes | 2 | 1% | 25.28 | 23.26 | 1.98 | 3.23 | 2.24 | 1.60 |
| one and a half refreshes or more | 5 | 2% | 42.56 | 40.45 | 2.06 | 2.90 | 22.25 | 1.36 |

### The shape of the slow frames

238 of 238 slow frames stand alone between ordinary ones; 0 sit in a run of two or more (the longest is 1).

| length of the slow frame | frames |
|---|---:|
| >100 ms | 0 |
| 50-100 ms | 1 |
| 33-50 ms | 5 |
| 25-33 ms | 232 |

### Are the slow frames at the same moment in two repeats of one seed and day?

Game time in one-second bins (30 physics ticks); a bin is slow when it holds a slow frame. Chance is the product of the two runs' shares of slow bins.

| batch | day | seed | bins | slow bins, run A | slow bins, run B | slow in both | expected by chance |
|---|---|---:|---:|---:|---:|---:|---:|
| batch2 | 3 | 1234 | 59 | 12 | 10 | 7 | 2.0 |
| batch2 | 8 | 1234 | 50 | 6 | 7 | 1 | 0.8 |

In all, 8 bins are slow in both repeats; chance alone gives 2.9.

### Frames of 50 ms or more that come back at the same tick in both repeats

| batch | day | seed | tick | ms, A | ms, B | largest excess in A | in B | agents | live events |
|---|---|---:|---:|---:|---:|---|---|---:|---:|
| batch2 | 3 | 1234 | 8 | 70.81 | 72.81 | crowd 47.79 | crowd 50.07 | 234 | 27 |

2 of the 3 frames of 50 ms or more (two repeats of each seed and day) are at a tick the other repeat's long frame shares.

### The 15 slowest frames

| run | tick | ms | largest excess | its ms | second | its ms | agents | live events | draw calls | scenery jobs |
|---|---:|---:|---|---:|---|---:|---:|---:|---:|---:|
| batch2 windowed-day8-seed1234-r2 | 706 | 53.93 | events | 43.16 | crowd | 0.74 | 50 | 42 | 245 | 0 |
| batch3 windowed-day1-seed4242-r1 | 468 | 45.37 | unit_draw | 30.18 | crowd | 1.39 | 216 | 39 | 167 | 2 |
| batch2 windowed-day8-seed1234-r1 | 706 | 41.41 | events | 33.61 | wait | 0.01 | 50 | 42 | 245 | 0 |
| batch2 windowed-day12-seed1234-r1 | 163 | 37.26 | resistance | 22.48 | physics_tail | 6.82 | 86 | 51 | 267 | 0 |
| batch2 windowed-day12-seed1234-r1 | 2235 | 34.82 | events | 25.25 | scenery | 1.00 | 86 | 45 | 251 | 0 |
| batch3 windowed-day3-seed67-r1 | 1330 | 34.05 | render | 25.57 | cues | 0.86 | 234 | 26 | 315 | 0 |
| batch2 windowed-day8-seed1234-r2 | 882 | 30.87 | render | 23.77 | draw | 0.35 | 50 | 41 | 258 | 0 |
| batch2 windowed-day3-seed1234-r2 | 1193 | 29.75 | render | 16.41 | scenery | 0.69 | 234 | 34 | 301 | 0 |
| batch3 windowed-day3-seed67-r1 | 274 | 29.41 | render | 16.44 | crowd | 1.22 | 234 | 27 | 156 | 0 |
| batch3 windowed-day3-seed67-r1 | 848 | 29.36 | render | 16.20 | crowd | 1.48 | 234 | 21 | 116 | 0 |
| batch3 windowed-day3-seed67-r1 | 659 | 29.33 | render | 16.35 | crowd | 0.71 | 234 | 22 | 112 | 0 |
| batch3 windowed-day3-seed67-r1 | 294 | 29.32 | render | 16.20 | crowd | 1.34 | 234 | 28 | 155 | 0 |
| batch3 windowed-day3-seed67-r1 | 301 | 29.26 | render | 16.05 | crowd | 1.05 | 234 | 27 | 156 | 0 |
| batch3 windowed-day3-seed67-r1 | 82 | 29.25 | render | 16.34 | crowd | 1.71 | 234 | 22 | 198 | 0 |
| batch3 windowed-day3-seed67-r1 | 829 | 29.25 | render | 16.39 | crowd | 1.19 | 234 | 21 | 123 | 0 |

Ordinary frame references (median of the frames under the line), ms:

- day 1, no-tick frame: whole 6.45; process_rest 0.59, events 0.20, cues 1.15, draw 0.11, render 4.47, wait 0.03
- day 1, tick frame: whole 11.92; physics_rest 0.59, physics_tail 0.15, process_rest 0.66, crowd 4.75, influence 0.02, events 1.79, cues 1.65, draw 0.14, render 2.01, resistance 0.01, unit_draw 0.00, rig 0.01, wait 0.03
- day 3, no-tick frame: whole 6.48; process_rest 0.56, events 0.21, cues 1.08, draw 0.20, render 4.54, wait 0.03
- day 3, tick frame: whole 12.17; physics_rest 0.49, physics_tail 0.15, process_rest 0.58, crowd 5.21, influence 0.02, events 1.50, cues 1.62, draw 0.27, render 1.88, resistance 0.01, unit_draw 0.00, rig 0.01, wait 0.03
- day 8, no-tick frame: whole 6.52; process_rest 0.66, events 0.25, cues 0.74, draw 0.28, render 4.47, wait 0.02
- day 8, tick frame: whole 10.71; physics_rest 0.37, physics_tail 0.13, process_rest 0.67, crowd 1.43, influence 0.02, events 1.88, cues 1.33, draw 0.39, render 2.49, resistance 0.01, unit_draw 0.00, rig 0.01, wait 0.02
- day 12, no-tick frame: whole 8.20; process_rest 0.53, events 0.24, cues 0.51, draw 0.13, render 6.52, wait 0.02
- day 12, tick frame: whole 8.44; physics_rest 0.38, physics_tail 0.12, process_rest 0.54, crowd 2.41, influence 0.02, events 1.59, cues 0.78, draw 0.20, render 2.00, resistance 0.01, unit_draw 0.00, rig 0.01, wait 0.02
- day 14, no-tick frame: whole 8.35; process_rest 0.54, events 0.23, cues 0.53, draw 0.17, render 6.86, wait 0.02
- day 14, tick frame: whole 8.34; physics_rest 0.36, physics_tail 0.10, process_rest 0.55, crowd 2.34, influence 0.02, events 1.48, cues 0.92, draw 0.25, render 1.97, resistance 0.01, unit_draw 0.00, rig 0.01, wait 0.02
