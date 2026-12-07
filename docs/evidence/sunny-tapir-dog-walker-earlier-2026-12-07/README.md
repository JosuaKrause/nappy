# The day-1 dog walker comes into view from the street before the junction box (sunny-tapir, send the dog walker earlier)

## Claim

On day 1 of the tutorial route, walking it bare (no crowd, no cars) at `Tuning.WALK_SPEED` with the view's
focus told where her camera looks each tick as the game tells it, on each of the 24 seeds of the city suites
(`tests/tutorial_walk_rig.gd`'s `seeds()`), lesson (3)'s dog walker (the man with the barking dog whom
the director sends toward her down her own sidewalk on its street) is **first wholly in view while she is still
on the street before the junction box that comes before his street, 206 to 306 px short of the box**, on every
seed, and **reaches her 3.0 to 4.1 s after he is wholly in view**. Before the change he was wholly in view with
her at the edge of that box (0 px short of it, "in the box" by the tile test) and reached her 1.1 to 1.4 s later.

| | Before | After |
|---|---|---|
| Created (the director's send) | t = 3.7 or 4.3 s, 390 px from her, her 251 px short of the box | t = 0.1 or 0.7 s, 658 or 680 px from her, her 576 or 535 px short of the box |
| First in sight (the plan's rule: wholly in view and ahead, or half a second partly in view) | t = 6.4 to 7.1 s, her 0 to 59 px short of the box | t = 3.4 to 3.7 s, her 279 to 306 px short of the box |
| First wholly in view | t = 7.1 to 7.4 s, her at the box's edge (0 px) | t = 3.7 to 4.2 s, her 206 to 306 px short of the box (all 24 on the street before) |
| Nearest approach | t = 8.2 to 8.8 s | t = 7.2 to 7.8 s |
| **Lead: wholly in view to nearest approach** | **1.1 to 1.4 s** | **3.0 to 4.1 s** |

Two classes of seed give the two ends: the street runs north of the box where she walks east (first wholly in
view t = 4.2 s, 206 px short, lead 3.0 s; sight by the half-second rule at t = 3.4 s), and south of it elsewhere
(wholly in view at once at t = 3.7 s, 306 px short, lead 4.1 s). A sprite's box rises above its feet, so a
thing coming in over the view's top edge is wholly in view only once its feet are a sprite's height inside, while
one coming in over the bottom edge has its box rising into view first: the south class is wholly in view sooner.

## What the change is

- `EventDirector._down_the_lessons_street()` going to the park creates him as far along his way from the street's
  far end as that way stays out of her view (`PendingWarning.furthest_out_of_sight_along()`), and at the far end
  where none of it is in view yet, as before; where the ground stops that run, the place is held to the same
  reach. Walking home it is as before (the far end, the plain reach).
- `EventDirector._lesson_walker_reach()` going to the park gains `LESSON_WALKER_HEAD_START` (2.5 s of her walking at
  `WALK_SPEED`, 230 px): the far end may be that much further from the view's centre when he sets off, so that
  he walks, out of her view, to where his street comes into it.
- `TutorialRoute.is_coming_to_lesson()` going to the park is every tile of the route from her front step through
  his street (it was the street before, the box and the street), since he is sent 2.5 s of her walking before
  that. Walking home it is unchanged.

## Limits

- One revision (the pull request's base, main at d3ff05207); no human played anything. A figure is a figure of this
  probe's walker, who walks the route's line at 92 px/s and is told the view each tick.
- Bare walks only. The 24 seeds show two geometries. The run pace (168 px/s) is held by
  `tests/test_tutorial_dog_walkers.gd` (first in view short of the box, every seed) and its lead is not
  measured here.
- The "nearest crosswalk" in the kept SEEN lines is the nearest crosswalk of any junction: before the change the
  box's (49 to 89 px), after it the one she has just left behind (34 to 48 px); the box's own crosswalk is 206
  to 306 px ahead of her when he is first wholly in view.
- Whether she can read the thought and cross in the lead is not measured and is the player's to judge by playing.
- **The market stall (lesson (2)) and he are on screen together for about 1.5 to 2.4 s**: the stall is wholly in
  view at t = 1.5 to 2.1 s and passed at t = 5.2 to 5.8 s, he is wholly in view at t = 3.7 to 4.2 s. Not re-timed;
  a pick open to the player's overturn (the record `2026-12-06-sunny-tapir`).

## The bursts

The day-1 walk on seeds 4400 (the street north of the box, her walking east) and 4524 (the street south of it),
each as two three-second bursts one after the other (`seed-<seed>-burst-1` from about 3.3 s into the run, `-burst-2`
from about 6.5 s), an MP4 from `tools/clip.sh`, its `burst.json` (the frames' measured times) and a contact sheet
of every sixth frame (`-sheet.png`, three by two, left to right and top to bottom). The man with the dog walks into the
view in burst 1 and passes her in burst 2; the market stall stands on the far sidewalk of the street she passes before.

Command, for a seed `S` with its script (`--walk`'s timed bearings, the rig's route cell centres from the doorstep, merged
where straight):

`tools/shot.sh /tmp/s.png 14 --seed S --day 1 --walk <script> --invincible --press snapshot_burst 3.3 --press snapshot_burst 6.5`

4400: `1.75@96@4.90@90@4.90@0@1.40@90@4.90@0@1.40@270@5.60@0@0.55@252@`;
4524: `2.34@132@4.90@90@3.50@180@1.40@90@4.90@180@1.40@270@7.00@180@0.55@252@`.

Limits: the walk is an open-loop script (a bearing is whole degrees), so she follows the rig's route only roughly, and on
4524 its first leg runs diagonally across the carriageway outside her door, as the rig's walk does, which is why a
thought about the road shows; `--invincible` keeps the cars from ending the day. The window shows the debug overlay
at the right. The timing is the window's, not the probe's: where the man comes into view in a burst is read off the
frames, and the probe's table above is the measurement. Source revision: the head of the pull request when the bursts
were made (the base plus this change), one run per seed, windowed at 1280x720.

## Command

`tools/test.sh probes/sunny_tapir_dog_walker.gd` (about a minute): 24 `DOGWALKER` lines, each with her place
(`street before`, `in the box` or `on his street`) and her distance from the box at his creation, first sight
and first wholly in view. `before.txt` was run with the director and route as on main, `after.txt` with the
change; each keeps the 24 `DOGWALKER` lines and the dog walker's 24 `SEEN` lines. The probe walks
`CurlyPuffinSight.Walk` (`tests/probes/curly_puffin_sight.gd`), which now also prints her place.