### Frames over a line, by day: how many, swap wait, short work or script work, and the largest-excess bucket

**Over 16.7 ms**

| day | frames | over | % | swap wait | short work, no swap wait | script work | largest excess (count) |
|---|---:|---:|---:|---:|---:|---:|---|
| 1 | 31577 | 368 | 1.17 | 265 | 103 | 0 | render 368 |
| 3 | 35821 | 478 | 1.33 | 342 | 133 | 3 | render 459, unit_draw 10, physics_tail 3, events 3 |
| 8 | 38572 | 45 | 0.12 | 26 | 10 | 9 | render 32, physics_tail 6, events 6, unit_draw 1 |
| 12 | 71925 | 603 | 0.84 | 471 | 123 | 9 | render 577, unit_draw 8, resistance 6, events 5 |
| 14 | 34922 | 78 | 0.22 | 56 | 18 | 4 | render 72, events 6 |
| all | 212817 | 1572 | 0.74 | 1160 | 387 | 25 | render 1508, events 20, unit_draw 19, physics_tail 13, resistance 6 |

**Over 25 ms**

| day | frames | over | % | swap wait | short work, no swap wait | script work | largest excess (count) |
|---|---:|---:|---:|---:|---:|---:|---|
| 1 | 31577 | 191 | 0.60 | 189 | 2 | 0 | render 191 |
| 3 | 35821 | 246 | 0.69 | 244 | 2 | 0 | render 246 |
| 8 | 38572 | 10 | 0.03 | 10 | 0 | 0 | render 10 |
| 12 | 71925 | 388 | 0.54 | 384 | 2 | 2 | render 386, physics_tail 2 |
| 14 | 34922 | 38 | 0.11 | 38 | 0 | 0 | render 38 |
| all | 212817 | 873 | 0.41 | 865 | 6 | 2 | render 871, physics_tail 2 |

Of the 865 swap-wait frames over 25 ms, the render's own CPU time (`render_cpu_usec`) has a median of 1.1 ms; `render - render_cpu` has a median of 17.3 ms (10th to 90th percentile 17.0 to 17.6), one 60 Hz refresh.

### By seed and the machine's load (the larger of before and after, per core)

**seed and load**

| group | runs | run order | frames | over 16.7 ms | % | swap wait | script work | over 25 ms | % | swap wait | script work |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| seed 1234, load 0.65 or more | 2 | 40 to 41 | 15083 | 305 | 2.02 | 232 | 2 | 187 | 1.24 | 184 | 1 |
| seed 1234, load under 0.65 | 8 | 15 to 37 | 50349 | 716 | 1.42 | 495 | 5 | 391 | 0.78 | 387 | 0 |
| seed 4242, load under 0.65 | 10 | 1 to 42 | 68243 | 189 | 0.28 | 142 | 12 | 73 | 0.11 | 73 | 0 |
| seed 67, load 0.65 or more | 1 | 33 to 33 | 14316 | 274 | 1.91 | 222 | 1 | 197 | 1.38 | 196 | 1 |
| seed 67, load under 0.65 | 9 | 8 to 34 | 64826 | 88 | 0.14 | 69 | 5 | 25 | 0.04 | 25 | 0 |

### By whether another engine was seen beside the run (`other_engines_seen`), with the runs' order

**another engine**

| group | runs | run order | frames | over 16.7 ms | % | swap wait | script work | over 25 ms | % | swap wait | script work |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| another engine seen | 17 | 20 to 42 | 120315 | 1464 | 1.22 | 1080 | 14 | 865 | 0.72 | 857 | 2 |
| none seen | 13 | 1 to 17 | 92502 | 108 | 0.12 | 80 | 11 | 8 | 0.01 | 8 | 0 |

