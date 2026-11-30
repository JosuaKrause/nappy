# Nearby scenery loading: boot, day start and memory, before and after

**Question.** The queue item that #445 deleted (prepare static visuals ahead of view) gated the work
on a measured startup, day-start, memory and frame-tail comparison. #445's merge recorded a boot time
and compared it with nothing. This compares the real `scenes/main.tscn` boot at the parent of #445's
merge, at the merge, and at main.

**Revisions** (clean detached checkouts, each imported and baked by `tools/check.sh`):

- parent: `9d3efb93e6f8d69b7709b07c6d6280f391231db9` (the commit before #445's merge)
- merge: `aae5c189bfe3a7d23530c6f06d17712c7d043807` (#445)
- main: `2165e1890f151661ae3f5dec7ff2911e7876571b`

**Command**, five runs per revision, interleaved (parent, merge, main, parent, ...):
`tools/test.sh probes/scenery_startup.gd --no-save` (`tests/probes/scenery_startup.gd`, headless,
Apple M2). The two older checkouts run a copy with an untyped `run(t)` (their runner has no
`TestRunner` class) and a runner that awaits a suite's `run` (`await suite.run(self)`, harness only);
the game code is untouched. The load averages read before and after are in `results.json`
(3.68 3.82 4.04 then 4.41 3.98 4.06): other sessions were using the machine, so a single run is noise and
the medians are what is read.

**Medians over five runs.**

| revision | runs | scene ready (ms) | boot to first frames (ms) | city generated (ms) | day 1 started (ms) | static memory added (MB) | peak static memory (MB) | nodes | objects |
|---|---|---|---|---|---|---|---|---|---|
| parent | 5 | 648 | 2543 | 500 | 1439 | 56.1 | 155.1 | 1446 | 7068 |
| merge | 5 | 510 | 2263 | 378 | 1347 | 44.6 | 155.6 | 1098 | 6145 |
| main | 5 | 597 | 2520 | 437 | 1680 | 62.4 | 239.7 | 1163 | 15663 |

Every run's figures, in order, are in `results.json`; no trial was dropped.

**Reading.** At #445's merge, against its parent, the median boot is shorter (2263 against
2543 ms), day 1 starts about as fast (1347 against 1439 ms), the memory the boot
adds is lower (44.6 against 56.1 MB) and the tree holds fewer nodes (1098 against
1446), which is the unloading's intent. The peak static memory is level (155.6 against 155.1 MB). Main is heavier
than either in peak memory (239.7 MB) and objects (15663); that includes everything added since and this
measurement does not attribute it to the scenery loading.

## Complete frames, windowed

**Command**, four rounds, interleaved (parent, merge, main, parent, ...), each in a window that took
no focus and was never raised, with no other windowed Godot running (`ps` read before):
`tools/run.sh --no-save --no-focus-pause --seed 4242 --invincible --frame-trace --after 27 --quit-when-still 3 --spawn arterial --walk 20e`.
`--frame-trace` records the interval between consecutive post-draw callbacks, the complete frame,
after five seconds of warm-up (`docs/TELEMETRY.md`, "Raw frame traces"); the same flags exist at all
three revisions. The main checkout of this run is `f615d9c53b843d951d1a45e84e74af272aada807`. `tools/machine-quiet.py --record`
was run before and after every launch; its readings, with every trial's trace summary, are in
`frame-traces.json`. Every trial drew (the `intervals` of each is above zero) and none is dropped.

**Medians over four rounds** (milliseconds):

| revision | rounds | frames | p50 | p95 | p99 | max (worst of four) | frames over 16.7 ms | load per core, low-high |
|---|---|---|---|---|---|---|---|---|
| parent | 4 | 2421 | 8.54 | 12.40 | 14.14 | 20.6 (worst 33.8) | 3 | 0.37-0.50 |
| merge | 4 | 2534 | 8.40 | 10.59 | 12.27 | 19.6 (worst 35.1) | 2 | 0.35-0.45 |
| main | 4 | 3071 | 5.07 | 15.42 | 16.49 | 26.4 (worst 46.1) | 39 | 0.35-0.54 |

**Reading.** At #445's merge, against its parent, the complete-frame tails are not worse: p95
10.59 against 12.40 ms, p99 12.27 against 14.14 ms, median of the per-run maximum
19.6 against 20.6 ms, and the median frame is level (8.40 against 8.54 ms). The walk
reaches the same city at the parent and the merge (one seed, adjacent revisions). Main is a different
game by now, with another city from the same seed, so its row is read as where the tails stand today
(p99 16.5 ms, more frames over a 60 Hz budget), not as a cost of the scenery loading.

**Limits.** The machine was busy in every trial (the load per core above, against machine-quiet's
0.25 threshold; other sessions' headless suites ran beside it), so the figures bound a difference of a
few milliseconds loosely and the per-run maxima, which move with a single scheduling stall, most of
all; four rounds on one walk and one seed are a reading, not a distribution of cities. The headless
boot and memory rows above stand beside this table. No frame was forced to draw; the trace records
none while a window is hidden, and each trial's frame count says it was not.
