# Hand the decisions a per-tick place of her own

**What to build.** A class that holds where her camera looks from on the tick, stepped once a tick by
the stroller after she has moved and handed in where the stroller's static
`Stroller.view_centre_of()` is read today. Its law is a fixed share of the way to her each tick
(`1 - (1 - 6/60)^3`, 0.271, which is what the engine's smoothing does at one frame a tick, to 0.05 px;
the record misty-penguin measures it) with the look-ahead offset the stroller already steps in
`_update_camera()` added after, taking the tick's own delta so a test that scales time scales it too.
It has no clock and no node: it is given her place and the offset. The stroller hands the camera node its
place with `position_smoothing_enabled` off and the physics interpolation left on, so a frame draws
between two tick places and a window's camera keeps its ease (it is tighter on a screen faster than 60
frames a second today, and the same on every machine after; the player is told in the pull request).
Follow `CrowdFocus` (`where()`, with a stroller's and a fixed one for rigs) for the shape of the seam.

**The one call that moves.** `EventManager._look_through_the_camera()` (`event_manager.gd:455`) is the
only place in `src/` that tells `VisibleView` where the camera looks from, and the only caller of
`Stroller.view_centre_of()`. It reads the new object instead; every reader of `world.visible_view()`
then reads the tick's place. `use_a_steady_camera()` and `--steady-camera` have nothing left to say
(the steady camera is the new place with no interpolation between ticks) and go with it; a headless run
needs no special camera.

**Which readers that moves** (the full list with lines is in the record misty-penguin): the fire seen
(`EventSpawner.summon_what_has_been_sighted()`), a charger's warning and a vehicle's stop
(`EventInstance._would_stand_in_her_view()`), the checkpoint guard's hut (`CheckpointController._hut_that_warns()`),
a pursuer's set-off (`SetOffWatch._out_of_sight()`), the director's sited-or-waits and lesson 3's dog
walker (`EventDirector`), the creation place of every row that arrives from out of sight
(`PendingWarning`, `SpawnSiting.start_out_of_sight()`), the resistance's placements and removals off the
view (`ResistanceDirector`, `ResistanceHappenings`, `ParkCordon`), day 13's task guard, the chalk mark
noticed and the poster crews; moves what she meets, not only when: the checkpoint guard's hut, the
director's choice of the next row, lesson 3's dog walker, the pursuers' starts, the resistance's
placements, day 13's guard in place or sent, and where the chalk mark stands. The hint bubbles, the
screen-edge badge and the page's counters read the same view and move by a tick or a pixel; one view
stays the one answer to "can she see it" (`VisibleView`'s header, inbox #581 in feathery-lynx), so they
move with it. Open to overturn: two views, the badge and bubbles on the drawn one, break "the one
answer". **What does not move**: the drawing gates (`DrawnView`, the events' looks), the scenery
residency, the crowd's out-of-view rule (it measures from her place on a played day and from the camera
only on a scene recipe's stretch), the opening shot's focus, the loss hold and the dev cameras.

**The margin.** Placing a thing "out of sight" asks the view grown by the most the drawn camera can
stand from the tick place, one tick of its travel: her top speed times the tick (`Tuning.RUN_SPEED` 168
px/s, 2.8 px a tick) with the look-ahead's own travel and the share's catch-up; measure it, and do not
reckon it, with the probe's `lag` line run for the new camera at the real tick. `SpawnSiting.seen_from()`
is where the whole view a placement is measured against is made, so the margin is added there once. A slow
machine that draws a frame after several ticks draws between the last two tick places, so the gap stays
one tick of travel and does not widen; say in the pull request whether the measurement bears that out.

**The test.** Two runs of one day are held equal with the drawn camera eased by
`tests/test_repeatable_day.gd`, changed to leave `use_a_steady_camera(true)` out (it goes) and to put the
second walk's frames out of step with the first's on purpose, not by luck (an `OS.delay_msec()` on every
third frame of the second walk), so the walks' frame deltas and counts differ by construction; the
probe measured the drawn camera parting in every such pair. It checks both halves: the cameras' own
places differ between the walks (so a camera that is not eased cannot pass) and her place and every
event's place agree on every tick. The new object has its own suite: two copies given the same places
and offsets agree whatever the frames between, and the share is the law above. `tests/test_no_pop_in.gd`
runs with the view grown by the margin, and `tests/test_main.gd`'s camera checks keep what they hold
(the camera is current and follows her) except the one that smoothing is on unless headless, which
becomes smoothing off on the node. The probe
`tests/probes/misty_penguin_camera_places.gd` is kept and its `CAMPROBE lag` line rerun with the new
camera.
