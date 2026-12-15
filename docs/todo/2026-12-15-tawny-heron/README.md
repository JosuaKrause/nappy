priority: next

# tawny-heron — The game's tests take half as long again as five weeks ago · filed 2026-12-15

**What it is.** The orchestrating session's own finding, not asked for by the player: CI's legs of the game's tests run close to 15 minutes, where the player chose twelve of them for about seven (inbox #1130 in brisk-moose: twelve shards instead of eight, trims of three sweeps, and no cutting of sweeps that found real bugs). A pull request waits that much longer, and every fix and review round with it. The bigger city makes it worse: longer blocks and wider streets are more ground for every suite that lays a city.

**What was measured** (2026-12-15, the `plan` job's table of each suite's time, against the one of 2026-11-10): all suites together 120 minutes of engine time against 83. Suites that did not exist then hold 23 of it. The suites that did grew by 15, most of it in a few: `test_spent_park` (127 to 319 s), `test_seals` (106 to 268), `test_regions` (62 to 202), `test_routes_fallen_trees` (67 to 188), `test_main` (30 to 136), `test_events_scheduler` (145 to 246), `test_routes_closures_c` (62 to 148). The heaviest new ones are `test_tutorial_dog_walkers` (213 s), `test_resistance_neighbor_walks` (165) and `test_scheduler_mouse_piles` (154).

**Items.**
- **Find what the time goes to**, in the fifteen heaviest suites: cities laid again that another check of the same suite has already laid, a dawn planned in full where the check reads one part of it, waits on frames, and whether the game's own dawn got slower over those weeks (a defect of its own, since she waits for it). `tools/test.sh` with one suite, and a probe that times laying a city and planning a day on `main` and on the commit of 2026-11-10.
- **Take out what is repeated without holding less**: the same seeds, the same checks, the same number of cities looked at. Each change is seen to fail on what it guarded before.
- **More legs only if that is not enough**, and then as a question to the player, since the count is theirs. An account runs a limited number of jobs at once, so more legs than that only wait.

**Beside it.** The test audit (`downy-plover`) removes tests that hold nothing; this entry removes no test.

**Proposed, not asked for**: the entry itself, its band and its order of steps.
