priority: later
after: 2026-12-29-leafy-quail

# sunny-lark — Checks, rigs and scenes that fail on their own, or check nothing · filed 2026-12-23

**It is about the old game** (suites, a rig and staged scenes of the old game), which gets no more work: it closes when that code goes (leafy-quail), unless the game in Rust has the same.

**Found by builders and reviewers of other pull requests, not asked for by the player.** Each is a fault of the project's own checks or measuring tools: a check that fails with the game right, a scene that checks nothing, a rig that reads open ground as shut. The band `later` is the filer's proposal.

**Beside it.** The entry plaid-quail holds the two checks of her door on day 4 in `tests/test_main.gd`, which fail on a loaded machine too, and the entry woolly-ibis holds the route rig's loop at a checkpoint's hut.

**Items.**
1. [the-rig-walks-past-a-guard-who-has-left-his-roadblock.md](the-rig-walks-past-a-guard-who-has-left-his-roadblock.md)
2. [the-opening-shot-and-orientation-checks-hold-under-load.md](the-opening-shot-and-orientation-checks-hold-under-load.md)
3. [the-scene-check-runs-without-a-sound-card.md](the-scene-check-runs-without-a-sound-card.md)
4. [the-city-trailer-scene-fits-its-time-limit.md](the-city-trailer-scene-fits-its-time-limit.md)
5. [the-patrol-car-scene-checks-that-the-car-stops.md](the-patrol-car-scene-checks-that-the-car-stops.md)
