# feathery-sparrow — The park's thought points the way on day 1 · 2026-12-20

The player: "the first day's park thought can have an arrow if on the second day it doesn't have an arrow", "that way the player is weaned gradually" (inbox #2417 in golden-raven). The plan: `docs/todo/2026-12-08-feathery-sparrow/plan.md`, its step A2. Evidence: `docs/evidence/feathery-sparrow-park-arrow-2026-12-20/`.

## What was built

On day 1 "I should take her to a park. She'll sleep there." carries the slim arrow beside the tree, pointing the route's next step, at both of its moments: eight seconds on the doorstep without leaving it, and the park coming into her view. On day 2 the tree stands alone. The cloud's arrow is the route's next step from where she stands, each tick it stands.

## Why the route got a reader of its own

The plan asked the route's `TutorialRoute.way_on()`. On all 150 walks of the first build the thought came when the park came into view, and that is in the route's last junction box, where `way_on()` answers no step: no walk had an arrow, and the doorstep moment needs a player who stands still for eight seconds. The player's note would have been met on paper only.

`TutorialRoute.way_to_park()` answers `way_on()` where that has a step, from the end cell the step into the park, and in the last box **per tile**, as the route's line goes from there: where her tile lies in the end cell's span along the box's edge, the step out to the cell, where it does not, the step across toward that span. Each outward step is one only where two of the route's rects share an edge, so a park across the last street has no step and no arrow. **Rejected: letting `way_on()` itself answer in the last box**, since `RouteLine` reads it and would draw one more corner into the route's line. **Rejected: one step for the whole box** (the first build): the cell lies against two of the box side's six tiles, and from the other four the step followed straight left the route onto the park street's far side on 32 of 60 cities (review 6428870304).

**The cloud takes the arrow of the route's next step each tick it stands** (the player's note is met by an arrow that is true, and a cloud that lost its arrow where the route turns showed the tree alone for a second step it could have pointed): the watcher asks again for its own cloud while it stands (it is told it stands by `is_over()` being asked of it each tick, which `HintWatch` does only for the showing watcher), and `stands_again()` makes the cloud carry the way it states, so the arrow turns with the route, is off where the route has no step (in the park, or off the route) and is back where there is one. One cloud, one counted show, the thought never put up again, so its line of words is not said again. A cloud that went up without an arrow (the park came into view from a side street) takes one when a step is there: an arrow true when shown is the rule, and nothing in the player's words speaks against it. **Rejected: letting the arrow come off for good when the step turns** (the first build, reviewed): the bubble went obsolete with it, so the cloud stood 2.3 to 3.9 s where main's stood 4.0 s, and a thought that was waiting came earlier. The wrong-way and turn-back clouds are unchanged: only the park's watcher asks again for its standing cloud.

## What was measured

Day 1, the line-following walk, seeds 1 to 150 and 2000 to 2059 (210 walks), her walk ticked on six seconds past the path's end: the thought comes on every walk with an arrow, and **at no tick does the cloud carry an arrow that is not the route's next step from her tile (0 ticks)**; 0 pointed away from what she then did. A walker who follows the steps straight from each tile the line enters the last box on reaches the park without leaving the route on all of them (0 bad, at most 12 steps). A cloud shows two arrows on 110 of the 210 and three on 100 (the one it went up with and one or two more as the route turns); it stands 4.0 s on all 210, as main's does, and her other thoughts, the words said and the ledger's counts are equal to a run with the park's way forced to none on all 210. The turns, when the next step changes after the arrow went up: right then up 58 (1.2 to 2.8 s after it went up), right then down 42 (1.4 s), down then left 65 and up then left 44 (2.1 s). Day 2, 150 seeds: the thought on 150, an arrow on none.

## What only a play can say

Whether an arrow up the street reads right while the park is seen to the side of it, and whether two seconds of it are enough.
