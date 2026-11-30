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

**Limits.** Headless: the CPU side only, with no draw, no GPU memory and **no frame tails**. The
complete-frame median, tails and maximum #445's gate named are not measured here (they need a window,
and the other sessions' load makes a windowed figure noise as well). Five runs per revision on a loaded
machine bound a difference of a few percent only loosely.
