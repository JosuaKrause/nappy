### Frames over a line, by day: how many, swap wait, short work or script work, and the largest-excess bucket

**Over 16.7 ms**

| day | frames | over | % | swap wait | short work, no swap wait | script work | largest excess (count) |
|---|---:|---:|---:|---:|---:|---:|---|
| 1 | 27346 | 7039 | 25.74 | 304 | 2936 | 3799 | crowd 4226, render 1229, events 602, scenery 348 |
| 3 | 30625 | 6360 | 20.77 | 518 | 2296 | 3546 | crowd 4703, render 1080, events 237, cues 145 |
| 8 | 41586 | 1995 | 4.80 | 451 | 1453 | 91 | render 842, events 634, scenery 267, crowd 80 |
| 12 | 70626 | 7559 | 10.70 | 1140 | 4752 | 1667 | crowd 2795, scenery 2116, render 1788, events 665 |
| 14 | 34719 | 3281 | 9.45 | 544 | 1972 | 765 | render 953, crowd 827, scenery 715, events 381 |
| all | 204902 | 26234 | 12.80 | 2957 | 13409 | 9868 | crowd 12631, render 5892, scenery 3569, events 2519, cues 897 |

**Over 25 ms**

| day | frames | over | % | swap wait | short work, no swap wait | script work | largest excess (count) |
|---|---:|---:|---:|---:|---:|---:|---|
| 1 | 27346 | 627 | 2.29 | 134 | 3 | 490 | crowd 450, render 147, unit_draw 18, cues 5 |
| 3 | 30625 | 915 | 2.99 | 136 | 0 | 779 | crowd 754, render 143, physics_tail 5, unit_draw 4 |
| 8 | 41586 | 83 | 0.20 | 61 | 0 | 22 | render 62, events 9, resistance 7, unit_draw 5 |
| 12 | 70626 | 276 | 0.39 | 122 | 6 | 148 | render 162, crowd 55, events 17, scenery 15 |
| 14 | 34719 | 339 | 0.98 | 200 | 5 | 134 | render 207, scenery 50, events 28, draw 23 |
| all | 204902 | 2240 | 1.09 | 653 | 14 | 1573 | crowd 1278, render 721, scenery 72, events 61, unit_draw 53 |

Of the 653 swap-wait frames over 25 ms, the render's own CPU time (`render_cpu_usec`) has a median of 1.4 ms; `render - render_cpu` has a median of 17.3 ms (10th to 90th percentile 17.0 to 17.7), one 60 Hz refresh.

### By seed and the machine's load (the larger of before and after, per core)

**seed and load**

| group | runs | run order | frames | over 16.7 ms | % | swap wait | script work | over 25 ms | % | swap wait | script work |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| seed 1234, load 0.65 or more | 3 | 7 to 9 | 13597 | 4182 | 30.76 | 151 | 2810 | 583 | 4.29 | 47 | 532 |
| seed 1234, load under 0.65 | 7 | 0 to 6 | 45202 | 530 | 1.17 | 414 | 9 | 139 | 0.31 | 134 | 5 |
| seed 4242, load 0.65 or more | 14 | 1 to 20 | 63699 | 10510 | 16.50 | 1027 | 3876 | 1217 | 1.91 | 256 | 956 |
| seed 4242, load under 0.65 | 1 | 0 to 0 | 3366 | 376 | 11.17 | 51 | 5 | 43 | 1.28 | 40 | 2 |
| seed 67, load 0.65 or more | 14 | 5 to 19 | 75037 | 10253 | 13.66 | 1202 | 3163 | 202 | 0.27 | 120 | 78 |
| seed 67, load under 0.65 | 1 | 6 to 6 | 4001 | 383 | 9.57 | 112 | 5 | 56 | 1.40 | 56 | 0 |

### By whether another engine was seen beside the run (`other_engines_seen`), with the runs' order

**another engine**

| group | runs | run order | frames | over 16.7 ms | % | swap wait | script work | over 25 ms | % | swap wait | script work |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| another engine seen | 39 | 0 to 20 | 198560 | 26121 | 13.16 | 2862 | 9867 | 2206 | 1.11 | 619 | 1573 |
| none seen | 1 | 1 to 1 | 6342 | 113 | 1.78 | 95 | 1 | 34 | 0.54 | 34 | 0 |

