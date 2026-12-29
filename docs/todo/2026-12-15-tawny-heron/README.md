priority: next
after: 2026-12-29-leafy-quail

# tawny-heron — The game's tests take half as long again as five weeks ago · filed 2026-12-15

**It is about the old game** (how long the old game's suites take), which gets no more work: it closes when that code goes (leafy-quail), unless the game in Rust has the same.

**What it is.** The orchestrating session's own finding, not asked for by the player: CI's legs of the game's tests run close to 15 minutes, so a pull request, and every fix and review round with it, waits that long. The bigger city makes it worse: longer blocks and wider streets are more ground for every suite that lays a city.

**What the player said about CI's time** (inbox #1130 in brisk-moose), asked whether CI should (a) run on twelve shards instead of eight, which the question estimated at about 7.1 minutes of wall time instead of 10.7, and (b) trim the mouse, badge and crowd-window sweeps but not the cordon spots or the reach seeds, direct quote: "yes, what you said (a) and (b) and no cutting sweeps that found real bugs".

**Read as**: a run of about the length the question named is what they wanted the twelve for, and no sweep that has found a real bug is made smaller to get it.

**What was measured** (2026-12-15, the `plan` job's table of each suite's time, against the one of 2026-11-10): all suites together 120 minutes of engine time against 83. Suites that did not exist then hold 23 of it. The suites that did grew by 15, most of it in a few: `test_spent_park` (127 to 319 s), `test_seals` (106 to 268), `test_regions` (62 to 202), `test_routes_fallen_trees` (67 to 188), `test_main` (30 to 136), `test_events_scheduler` (145 to 246), `test_routes_closures_c` (62 to 148). The heaviest new ones are `test_tutorial_dog_walkers` (213 s), `test_resistance_neighbor_walks` (165) and `test_scheduler_mouse_piles` (154).

**Items**, in this order: [take-out-the-repeats.md](take-out-the-repeats.md), [more-legs-if-needed.md](more-legs-if-needed.md).

**Where the time goes** is measured: the record `tools/decisions.sh tawny-heron`, the tables in `docs/evidence/tawny-heron-suite-time-2026-12-15/`. In the fifteen heaviest suites, 1,040 of 2,390 seconds are growing a day's routes, and half of those go to a tree the same suite has grown before. Those figures are from before a tree took about half as long (the record crisp-puffin), so a repeated tree now costs about half as much.

**Beside it.** The test audit (`downy-plover`) removes tests that hold nothing; this entry removes no test.

**Proposed, not asked for**: the entry itself, its band and its order of steps.
