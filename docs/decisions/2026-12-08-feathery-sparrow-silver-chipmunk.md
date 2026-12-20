# feathery-sparrow — The park's thought points the way on day 1 · 2026-12-20

The player: "the first day's park thought can have an arrow if on the second day it doesn't have an arrow", "that way the player is weaned gradually" (inbox #2417 in golden-raven). The plan: `docs/todo/2026-12-08-feathery-sparrow/plan.md`, its step A2. Evidence: `docs/evidence/feathery-sparrow-park-arrow-2026-12-20/`.

## What was built

On day 1 "I should take her to a park. She'll sleep there." carries the slim arrow beside the tree, pointing the route's next step, at both of its moments: eight seconds on the doorstep without leaving it, and the park coming into her view. On day 2 the tree stands alone. The arrow is over the tick the route's next step from where she stands is another, and none was ever shown where the cloud went up without one.

## Why the route got a reader of its own

The plan asked the route's `TutorialRoute.way_on()`. On all 150 walks of the first build the thought came when the park came into view, and that is in the route's last junction box, where `way_on()` answers no step: no walk had an arrow, and the doorstep moment needs a player who stands still for eight seconds. The player's note would have been met on paper only.

`TutorialRoute.way_to_park()` answers `way_on()` where that has a step, from the end cell the step into the park, and in the last box **per tile**, as the route's line goes from there: where her tile lies in the end cell's span along the box's edge, the step out to the cell, where it does not, the step across toward that span. Each outward step is one only where two of the route's rects share an edge, so a park across the last street has no step and no arrow. **Rejected: letting `way_on()` itself answer in the last box**, since `RouteLine` reads it and would draw one more corner into the route's line. **Rejected: one step for the whole box** (the first build): the cell lies against two of the box side's six tiles, and from the other four the step followed straight left the route onto the park street's far side on 32 of 60 cities (review 6428870304).

A cloud that went up with no arrow never loses one: `is_over()` is true only for a cloud that went up with an arrow, so a thought that came while she was off the route stands its whole time.

## What was measured

Day 1, the line-following walk, seeds 1 to 150 and 2000 to 2059 (210 walks), her walk ticked on six seconds past the path's end: the thought comes on every walk with an arrow; a walker who follows the steps straight from each tile the line enters the last box on reaches the park without leaving the route on all of them (0 bad, at most 12 steps); the step points at ground she cannot walk on, or away from the park, from none. The arrow comes off on all 210 as her next step turns, and a cloud with it stands 2.3 to 3.9 s (3.2 s on 109 of them) where one without stands 4.0 s on all 210: an arrow that is no longer true makes the bubble obsolete, which is the rule for every arrow. The turns: right then up 58 (1.2 to 2.8 s after it went up), right then down 42 (1.4 s), down then left 65 and up then left 44 (2.1 s), down then right 1. On 58 of 210 the arrow goes up again where the way is the same as before (her next step is again the one the cloud went up with, and the arrow comes back with it). Day 2, 150 seeds: the thought on 150, an arrow on none. Her other thoughts equal those of a run with the park's way forced to none on the walks to the park's thought, and differ in 27 of 210 afterwards, within the six seconds: the park's cloud stands less time, so a thought that was waiting can come earlier.

**Proposed, not built**: a cloud still up could take the new step's arrow instead of losing it. It is small in `HintWatch` (a standing cloud whose arrow is untrue and whose watcher states another way takes it, which `stands_again()` does for the wrong-way and turn-back clouds), the rule allows it since the arrow shown is true when shown, and it would keep the cloud's 4.0 s.

## What only a play can say

Whether an arrow up the street reads right while the park is seen to the side of it, and whether two seconds of it are enough.
