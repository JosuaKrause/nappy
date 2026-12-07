# sunny-tapir — The day-1 dog walker comes into view from the junction, where the crosswalk is · 2026-12-07

The entry's third item, send the dog walker earlier (fork 14.1 of the entry's plan, `plan.md` beside its README, whose making `2026-12-06-curly-puffin` records), is built and its item file is gone.

## What the player asked

The routing decision comes when the obstacle is seen, and a tutorial that shows a thought only after the player has met the trouble is the same as no tutorial (inbox #2045 in teal-gecko). The lessons and their order are the player's (gentle-owl #1253) and are unchanged. How the dog walker is sent is the orchestrator's design (`2026-10-24-grassy-beaver-golden-puffin`), not the player's words, so the change keeps its hold (nothing else is handed out on the route before the park) and moves only when he is created.

## What was built

The dog walker whom day 1 sends toward her down the line's sidewalk of lesson (3)'s street is created out of her sight and walks into her view while she is still on the street before the junction box before his street, where its crosswalk is. In the director, `_down_the_lessons_street()` creates him as far along his way from the street's far end as that way stays out of her view (`PendingWarning.furthest_out_of_sight_along()`), and at the far end where none of it is in view yet; `_lesson_walker_reach()` allows the far end to be `LESSON_WALKER_HEAD_START` (2.5 s of her walking) further from the view's centre; and `TutorialRoute.is_coming_to_lesson()` going to the park covers the route from her front step through his street. Walking home, and the second dog walker, are unchanged: the head start and the siting at the edge of her view apply to the walk out alone, and `tests/test_tutorial_dog_walkers.gd` holds the second walker's nearest approach as it was (3.2 px walking, 4.0 running). `tests/test_tutorial_dog_walkers.gd` holds that he comes into her view short of the box on every seed, walking and running.

## Measured

Walking day 1 bare on the 24 seeds of the city suites, with the view's focus told as the game tells it (`tests/probes/sunny_tapir_dog_walker.gd`; `docs/evidence/sunny-tapir-dog-walker-earlier-2026-12-07/` keeps both outputs):

| | Before | After |
|---|---|---|
| Created | t = 3.7 or 4.3 s, 390 px from her, she 251 px short of the box | t = 0.1 or 0.7 s, 658 or 680 px from her, she 576 or 535 px short |
| First in sight (the plan's rule) | t = 6.4 to 7.1 s, she 0 to 59 px short of the box | t = 3.4 to 3.7 s, she 279 to 306 px short |
| First wholly in view | t = 7.1 to 7.4 s, she at the box's edge | t = 3.7 to 4.2 s, she 206 to 306 px short |
| Wholly in view to nearest approach | 1.1 to 1.4 s | 3.0 to 4.1 s |

Whether she can read the thought and cross in that lead, and whether the stall and he on screen together read as two lessons, are not measured; the player judges them by playing.

## Picks open to the player's overturn

Built on both planners' recommendation (inbox #1831 in dotted-raven); if the player overturns it, the director change is dropped.

- **The 2.5 s head start** is measured and picked, not derived; it makes him created at the first tick of the walk on half the seeds.
- **Created at the edge of her view** where part of his street is in it, not always at the far end.
- **The "coming" ground from her front step**, so he can be sent that early.
- **The overlap with the market stall (lesson (2))**: the "coming" ground begins at her front step, so he is wholly in view (t = 3.7 to 4.2 s) while the stall on the far sidewalk is still ahead of her (wholly in view at t = 1.5 to 2.1 s, passed at t = 5.2 to 5.8 s). Both are on screen for about 1.5 to 2.4 s; before the change he came into view after she had passed it. The order of first sight and of meeting is kept (gentle-owl #1253), and the overlap is not re-timed. The alternative is a send that brings him into view only once the stall is passed, which keeps the lessons apart at a shorter lead than 3.0 to 4.1 s.
- **The stronger reading of "in view from the junction box"**: in view while she is still short of the box, since by the tile test she was already "in the box" before.

## Rejected

Widening only the director's reach changed nothing: the route's "coming to the street" ground began 251 px short of the box, so no earlier send was asked. The ground had to widen with it.
