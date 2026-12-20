# feathery-sparrow — The park's thought points the way on day 1 · 2026-12-20

The player: "the first day's park thought can have an arrow if on the second day it doesn't have an arrow", "that way the player is weaned gradually" (inbox #2417 in golden-raven). The plan: `docs/todo/2026-12-08-feathery-sparrow/plan.md`, its step A2. Evidence: `docs/evidence/feathery-sparrow-park-arrow-2026-12-20/`.

## What was built

On day 1 "I should take her to a park. She'll sleep there." carries the slim arrow beside the tree, pointing the route's next step, at both of its moments: eight seconds on the doorstep without leaving it, and the park coming into her view. On day 2 the tree stands alone. The arrow is over the tick the route's next step from where she stands is another.

## Why the route got a reader of its own

The plan asked the route's `TutorialRoute.way_on()`. On all 150 walks of the first build the thought came when the park came into view, and that is in the route's last junction box, where `way_on()` answers no step: no walk had an arrow, and the doorstep moment needs a player who stands still for eight seconds. The player's note would have been met on paper only.

`TutorialRoute.way_to_park()` answers `way_on()` where that has a step, in the last box the step toward the route's end cell, and from the end cell the step into the park, each read off the rects the route already lays and only where two of them share an edge; a park across the last street has no step and no arrow. **Rejected: letting `way_on()` itself answer in the last box**, since `RouteLine` reads it and would draw one more corner into the route's line.

## What was measured

Seeds 1 to 150 and 1000 to 1149, day 1, the line-following walk: the thought comes once on 300 of 300 walks, with an arrow on 300; the step points at ground she cannot walk on, or away from the park, from none of the 40 tiles of the last box and the end cell on any walk. The arrow comes off as she steps out of the box, 1.6 to 3.5 s after it went up, 2.1 s in the middle. Day 2, 150 seeds: the thought on 150, an arrow on none. Her other thoughts are equal on all 300 walks to those of a run with the park's way forced to none.

## What only a play can say

Whether an arrow up the street reads right while the park is seen to the side of it, and whether two seconds of it are enough.
