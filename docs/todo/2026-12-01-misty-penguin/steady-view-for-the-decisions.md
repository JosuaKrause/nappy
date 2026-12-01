# Hand the decisions the camera's own per-tick place

**What to build.** One object holds where her camera looks from on the tick: it is told the camera's
`get_screen_center_position()` once a tick, right after the camera's own physics step, by a node that is the
stroller's child after the `Camera2D` (so it runs after the camera's step in the same tick; the probe's
`AfterTheCamera` in `tests/probes/misty_penguin_camera_places.gd` is the shape), and is handed to
`EventManager` where the static `Stroller.view_centre_of()` is read today. Reading the camera later is
the mistake: every drawn frame overwrites that place with the interpolated one, so a read at the top of
the next tick answers a fact of the frame. Nothing here steps a smoothing, and no law or constant is
written: the camera's own step (`position_smoothing_speed` times the tick's delta, the engine's) is what
the object reports, whatever the tick's length (the suites run it at 4 times the game's 30 ticks a
second, `Engine.time_scale` 4). Follow `CrowdFocus` (`where()`, with a stroller's and a fixed one for
rigs) for the shape of the seam. Where the manager runs before or after the stroller in the tick decides
whether it reads this tick's place or the last one's; either is deterministic and the margin below is one
tick wider for the second. Read the order, hold it with a test.

**The one call that moves.** `EventManager._look_through_the_camera()` (`event_manager.gd:455`) is the only
place in `src/` that tells `VisibleView` where the camera looks from, and the only caller of
`Stroller.view_centre_of()`. It reads the new object; every reader of `world.visible_view()` then reads the
tick's place. The camera keeps smoothing and interpolation on in the game, so the picture is as it is today
on every screen (the engine camera takes its steps on the tick under interpolation, so screen rate changes
nothing); a window's look does not change. `use_a_steady_camera()` and `--steady-camera` then have nothing
left to decide for the sight tests and can go. If a camera with smoothing on and interpolation off is ever
wanted, it is switched **before it enters the tree**: switched after, the engine keeps a smoothing step on
every drawn frame (the record misty-penguin), which is why the steady camera's open point in the record
sunny-swan parted; the steady camera itself, smoothing off, agrees either way.

**Which readers that moves** (the full list with lines is in the record misty-penguin): the fire seen
(`EventSpawner.summon_what_has_been_sighted()`), a charger's warning and a vehicle's stop
(`EventInstance._would_stand_in_her_view()`), the checkpoint guard's hut (`CheckpointController._hut_that_warns()`),
a pursuer's set-off (`SetOffWatch._out_of_sight()`), the director's sited-or-waits and lesson 3's dog
walker (`EventDirector`), the creation place of every row that arrives from out of sight
(`PendingWarning`, `SpawnSiting.start_out_of_sight()`), the resistance's placements and removals off the
view (`ResistanceDirector`, `ResistanceHappenings`, `ParkCordon`), day 13's task guard, the chalk mark
noticed and the poster crews; they move what she meets, not only when: the checkpoint guard's hut, the
director's choice of the next row, lesson 3's dog walker, the pursuers' starts, the resistance's
placements, day 13's guard in place or sent, and where the chalk mark stands. The hint bubbles, the
screen-edge badge and the page's counters read the same view and move by a tick or a pixel; one view
stays the one answer to "can she see it" (`VisibleView`'s header, inbox #581 in feathery-lynx), so they
move with it. Open to overturn: two views, the badge and bubbles on the drawn one, break "the one
answer". **What does not move**: the drawing gates (`DrawnView`, the events' looks), the scenery
residency, the crowd's out-of-view rule (it measures from her place on a played day and from the camera
only on a scene recipe's stretch), the opening shot's focus, the loss hold and the dev cameras.

**The margin.** Placing a thing "out of sight" asks the view grown by the most the drawn camera can
stand from the tick place: the drawn camera is drawn between the last two tick places, so at most one
tick of its travel. At 30 ticks a second her top speed (`Tuning.RUN_SPEED`, 168 px/s) is 5.6 px a tick, with
the look-ahead's own travel on top; measure it, do not reckon it, with the probe's `lag` and `steady` lines
run for the new reader at the real tick. The margin goes in **both** places the placing view is made:
`SpawnSiting.seen_from()` (the `OUT_OF_SIGHT` rule) and `on_the_view()` / `draws_on_the_view()`
(`spawn_siting.gd:241-280`, the `OFF_THE_VIEW` and `DRAWING_OFF_THE_VIEW` rules, which both read the
one rect `_whole_view()` answers from `_view.call().camera_view()`, `draws_on_the_view()` once for its
prefilter and its five corners: the resistance's dozen placements, `ResistanceHappenings`,
`ParkCordon` and `across_the_street()` through `ACROSS`), or in one helper both use; a margin in only
one leaves the other measured against the bare tick view, where a relocated mark can stand just off the tick
view and inside the drawn one. A slow machine that draws one frame after several ticks draws between the
last two tick places, so the gap stays one tick of travel; say in the pull request whether the
measurement bears that out.

**The test.** Two runs of one day are held equal with the drawn camera (`tests/test_repeatable_day.gd`,
changed to leave `use_a_steady_camera(true)` out) and with the second walk's frames put out of step with
the first's on purpose, not by luck (an `OS.delay_msec()` on every third frame of the second walk): that
run has not been made. The probe's free-frame pairs, with no delay, already part with the shipped camera
when the sight tests read the top-of-tick place (every such pair, ticks 156 to 158), so the test fails
before the change. It checks both halves: the cameras' own drawn places differ between the walks (so a
camera that is not interpolated cannot pass) and her place and every event's place agree on every tick.
The new object has its own suite: told the same places in two orders of frames it answers the same, and
it answers what the camera held after its step, not a later place. `tests/test_no_pop_in.gd` runs with the
view grown by the margin, and `tests/test_main.gd`'s camera checks keep what they hold except the one
that smoothing is on unless headless, which goes with the steady camera. The probe is kept and its
`tickplace` and `steady` lines rerun with the new reader.
