# Frame time with the splash and without it

Four 14 s runs of `tools/shot.sh <out>.png 14 --seed 4242 --spawn edge:s --invincible --frame-record`,
alternated (on, off, on, off), the first 150 frames dropped, on a windowed desktop run with the
machine otherwise quiet. Times are per frame, from the frame record's `frame_usec` and `render_usec`.

| Run | Frames | Mean ms | p50 ms | p95 ms | Render mean ms |
|---|---|---|---|---|---|
| splash on | 3234 | 4.04 | 2.98 | 8.11 | 2.13 |
| splash off | 2941 | 4.41 | 3.06 | 8.14 | 2.42 |
| splash on | 2919 | 4.46 | 3.07 | 8.11 | 2.48 |
| splash off | 2944 | 4.40 | 3.11 | 8.49 | 2.35 |

Run-to-run noise (about 0.4 ms in the mean) is larger than any difference between on and off, so the
strip's cost, a shader over at most 4 pixel rows along the wall, is below what this measures. No
shader runs over the water's pixels. Desktop numbers only: a phone's renderer is untried.
