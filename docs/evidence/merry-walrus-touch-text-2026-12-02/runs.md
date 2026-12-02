# The runs

One windowed run of `measure.py` each (`../merry-walrus-what-is-left-2026-12-01/measure.py`, unchanged, and a copy of it with `1280x720` replaced by `1920x1080` for the larger window), one engine of mine at a time, `ps` showing no other windowed Godot. `tools/machine-quiet.py --record` read the machine before each run; **one run started quiet by its line** (0.25 load per core, the 11 / 67 main run at 0.237); the load before a run was 0.26 to 0.53 in the others, with other agents' headless Godot processes beside some (the last column, counted by `measure.py`'s sampler during the run).

Order: the main and the first build of each walk alternated (main first on walks 0, 2 and 4, the first build first on 1, 3 and 5), then the built cut's six walks and its two at 1920x1080 after them, so the built cut ran later in the session than the others, which does not favour it if heat or load matters.

| run | seconds | load per core before | memory level | other engines seen |
|---|---:|---:|---:|---:|
| 8 / 4242 main | 61.3 | 0.358 | 1 | 0 |
| 8 / 4242 first build | 61.0 | 0.516 | 1 | 0 |
| 8 / 4242 built cut | 61.2 | 0.427 | 1 | 2 |
| 10 / 4242 main | 117.8 | 0.525 | 1 | 4 |
| 10 / 4242 first build | 117.6 | 0.503 | 1 | 4 |
| 10 / 4242 built cut | 117.7 | 0.342 | 1 | 2 |
| 11 / 4242 main | 68.1 | 0.465 | 1 | 5 |
| 11 / 4242 first build | 68.2 | 0.528 | 1 | 3 |
| 11 / 4242 built cut | 68.0 | 0.323 | 1 | 2 |
| 8 / 67 main | 63.7 | 0.406 | 1 | 0 |
| 8 / 67 first build | 63.7 | 0.457 | 1 | 0 |
| 8 / 67 built cut | 63.7 | 0.263 | 1 | 1 |
| 10 / 67 main | 60.9 | 0.377 | 1 | 0 |
| 10 / 67 first build | 61.0 | 0.356 | 1 | 0 |
| 10 / 67 built cut | 60.9 | 0.308 | 1 | 0 |
| 11 / 67 main | 73.5 | 0.237 | 1 | 0 |
| 11 / 67 first build | 73.5 | 0.287 | 1 | 0 |
| 11 / 67 built cut | 73.5 | 0.3 | 1 | 1 |
| 1080p 8 / 4242 main | 61.3 | 0.475 | 1 | 3 |
| 1080p 8 / 4242 first build | 61.2 | 0.395 | 1 | 0 |
| 1080p 8 / 4242 built cut | 61.3 | 0.367 | 1 | 1 |
| 1080p 10 / 67 main | 61.3 | 0.384 | 1 | 3 |
| 1080p 10 / 67 first build | 61.2 | 0.346 | 1 | 0 |
| 1080p 10 / 67 built cut | 61.3 | 0.312 | 1 | 1 |
