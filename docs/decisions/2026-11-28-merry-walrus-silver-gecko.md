# merry-walrus — Day 10's neighbor start spread over ticks: designed twice, counted on 43 cities and not built, since 4 of 43 have a unit of 8 ms or more in the touch · 2026-12-14

*(the item `place-the-task-in-pieces.md` of the entry, its first bullet; the evidence is `docs/evidence/merry-walrus-neighbor-count-2026-12-14/`.)* Nothing of this is in the tree.

**What was asked of the work.** The touch of day 10's mark places the neighbor who walks home in one physics callback (`ResistanceDirector._send_the_neighbor_home()`). Making the pieces cheaper is spent (merry-walrus-tiny-panda, merry-walrus-round-sparrow), so the question was whether the work can be spread over time with every placement unchanged.

**It can.** A throwaway trial placed the neighbor over 2 to 22 physics ticks (headless, seeds 4242, 1234 and 67, three interleaved rounds): the largest `resistance` bucket of a tick fell from 41 to 42 ms to 6.3 to 6.8 on seed 1234, from 9.0 to 9.3 to 4.5 to 5.1 on seed 67 and from 6.4 to 4.9 on seed 4242. The start, the walk, the `contact` and `roll` lines and the lines of `probes/director_placement_fingerprint.gd` were main's. The `ahead` lines were not on two of three seeds, since the route walker gets its task later and walks differently. At 30 physics ticks a second, 22 ticks are about 0.7 s in which the task has no place.

**Two plans were made apart, by Fable and by Opus**, and both put the count below before any build. They were not taken through critiques, since the count decides the question.
- *Opus:* after the touch, on a fixed schedule of ticks, with the units along the walk worked out by the events' own work-ahead and recorded whole on a fixed tick; the task's line at once, the red arrow and the neighbor up to 0.5 s later. No hold on the events. The clock decides only how much is worked out ahead, at most 4 ms a tick, and never on which tick anything is placed (or the same walk would place on another tick on another machine).
- *Fable:* before the touch. While she nears the mark, a forecast works out the first walk on a copy of the day's stream, with her place put on the mark, and the events work those units ahead, recorded nowhere; the touch then places as it does now, on the same tick, and nothing in play changes.

**The count** (43 cities, seeds 1 to 40, 4242, 67 and 1234, day 10, headless `--route` walks, two runs each):
- The units drawn in the touch take 8 ms or more on 4 cities (9.3 percent: seeds 1234 28.8 ms, 35 22.4, 6 16.9, 40 8.8) and 10 ms or more on 3 (7.0 percent). The median is 0.6 ms and the 90th percentile 5.6.
- The whole touch is 7.9 ms at the median and 13.2 at the 90th percentile. No other piece is over 5.5 ms, and no touch sweeps a walk field afresh. These are headless runs on a desktop and do not compare with the windowed laptop figures of the earlier records (14 to 17 ms on seeds 4242 and 1234).
- With her place put on the mark, and at eight points 36 px round it, the start comes out as the touch's own on 34 cities. Of the four heavy ones it does on three; on seed 1234, the worst, it does not.

**Why it is not built.** Both plans set the bar at one city in ten, before the count, and it is under it. What is left is one hitch of one to three frames, once in a run, on about one city in eleven. The cure is three pull requests and a second way to place a task; the plan that changes nothing in play does not reach the worst city. The bar is the planners' and the choice the orchestrator's, open to the player's overturn: the review item merry-walrus-mossy-stork asks whether they feel any lag.

**If it is taken up again:** Fable's plan first, since a player notices nothing of it. A window after the touch needs the player's word on the late arrow.

**Rejected.** A hold on the events' draws while the neighbor is placed (held and not held, the run logs are the same on three seeds). A wall-clock budget that decides when the neighbor stands (inbox #1521 in breezy-magpie: the same play gives the same day). Measuring the 400 px the start keeps from her from the mark in place of from her (it would be known ahead and changes some days' start).
