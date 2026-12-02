# The touch's frame, main against the change

Source: `analyze.py` over the run folders (not kept; 18 windowed 1280x720 runs and 6 at 1920x1080, one engine at a time). The touch frame is main's
frame with the largest `physics_tail` after the first 20 physics ticks (the mark's touch, 7.2 to 7.8 ms), and the frame at the same physics tick (within 2) of the
other runs of that walk. `elsewhere` is the largest `physics_tail` of the run outside the touch.

## 1280x720, the six walks

| day / seed | touch tick | main tail ms | main frame ms | first build tail ms | first build frame ms | built cut tail ms | built cut frame ms | elsewhere main / built ms | load per core (main / built) |
|---|---|---|---|---|---|---|---|---|---|
| 8 / 4242 | 158 | 7.2 | 19.4 | 0.7 | 12.8 | 0.7 | 13.7 | 0.8 / 0.8 | 0.36 / 0.43 |
| 10 / 4242 | 80 | 7.7 | 50.8 | 0.6 | 40.7 | 0.6 | 41.6 | 1.1 / 1.1 | 0.53 / 0.34 |
| 11 / 4242 | 80 | 7.7 | 24.6 | 0.4 | 15.4 | 0.4 | 17.6 | 1.2 / 1.2 | 0.47 / 0.32 |
| 8 / 67 | 363 | 7.8 | 17.3 | 0.7 | 11.3 | 0.7 | 10.1 | 0.8 / 1.0 | 0.41 / 0.26 |
| 10 / 67 | 397 | 7.8 | 31.4 | 0.6 | 24.2 | 0.5 | 23.6 | 1.0 / 1.0 | 0.38 / 0.31 |
| 11 / 67 | 394 | 7.5 | 20.5 | 0.3 | 12.8 | 0.4 | 12.9 | 1.4 / 1.6 | 0.24 / 0.30 |

## The dawn: what the HUD's warm-up took when the mark was offered, and when the perform step was offered after its touch (`[WARMUP]` lines of the built cut's runs)

| day / seed | the mark offered at the dawn ms | the perform step offered after the touch ms |
|---|---:|---:|
| 8 / 4242 | 6.64 | 0.00 |
| 10 / 4242 | 7.33 | 0.00 |
| 11 / 4242 | 7.79 | 0.00 |
| 8 / 67 | 6.61 | 0.00 |
| 10 / 67 | 7.28 | 0.00 |
| 11 / 67 | 7.72 | 0.00 |

## 1920x1080 (content scale 1.5)

| day / seed | touch tick | main tail ms | main frame ms | first build tail ms | first build frame ms | built cut tail ms | built cut frame ms | elsewhere main / built ms | load per core (main / built) |
|---|---|---|---|---|---|---|---|---|---|
| 8 / 4242 | 158 | 10.8 | 23.3 | 10.3 | 23.0 | 0.7 | 13.8 | 0.8 / 0.8 | 0.47 / 0.37 |
| 10 / 67 | 397 | 11.0 | 33.6 | 12.0 | 37.2 | 0.6 | 23.0 | 1.0 / 1.0 | 0.38 / 0.31 |

