# misty-penguin — Measure first: the drawn camera's place follows the frame loop, and who reads it · 2026-12-01

The entry misty-penguin proposed that the decisions that read the drawn camera's view
(`VisibleView`, told each tick by `EventManager._look_through_the_camera()` from
`Stroller.view_centre_of()`) read instead "the camera's own smoothed place on each physics tick",
on the strength of the record sunny-swan: with the camera's physics interpolation off and its
smoothing on, two runs of day 8 still parted, which nothing explained. This record measures that and
lists every reader of the view.

## What was measured

The game ticks 30 times a second (`project.godot`). The probe `tests/probes/misty_penguin_camera_places.gd`
walks day 8 (run seed 777, city seed 4242) through the route rig on real frames, as
`tests/test_repeatable_day.gd` does (one tick a frame at `Engine.time_scale` 4, so a tick is 4/30 s
unless said), three times for each of the four combinations of the camera's smoothing and physics
interpolation, and compares walks 2 and 3 with walk 1, tick by tick: the camera's
`get_screen_center_position()` at the top of the tick, the same place read **right after the camera's
own physics step** by a node that runs after it in the same tick, the view `VisibleView` was told, her
place, every event's place and the surroundings' own run-log lines. The evidence folder
`docs/evidence/misty-penguin-camera-places-2026-12-01/` holds the outputs, commands and limits (one seed,
one day, a busy machine).

**The mechanism** is the reviewer's reading of Godot 4.7.2's `camera_2d.cpp` and `node.cpp`, which the
measurements bear out. With interpolation on, smoothing steps only on the tick, and every drawn frame
overwrites the screen centre with the interpolated value. Switching interpolation off **after the camera
entered the tree** leaves the engine's per-frame update on, so each drawn frame takes a further smoothing
step: steps a tick are 1 plus the frames drawn in it (and the engine's own FIXME says the transform may be
asked several times a frame).

- **Interpolation on, as the game ships it: the camera's place after its physics step agrees across
  runs on every tick**, 0 of 360 differing, on free frames and on fixed ones, smoothing on or off. The
  place read at the top of a tick, after a frame, differs on every tick (up to 20 px at the suite's pace,
  2.0 px at the real tick), and every such pair parted at the loose dog's sending-in, ticks 156 to 158
  (one run-log line reads 398px against 397px). So the engine camera has a per-tick place; the sight tests
  read it at the wrong moment.
- **Both off: the camera agrees on every tick** and nothing parts.
- **Smoothing on and interpolation off, switched after the camera entered the tree** (as
  `Stroller._apply_the_camera_mode()` does, from `_ready()`): the place still follows the frame loop. It
  differs by up to 0.1 px on 126 to 149 of 360 ticks at the suite's pace and up to 1.4 px on almost
  every tick at the real tick with frames as they come. With two frames a tick (`--fixed-fps 60`) three
  steps a tick of `6 * delta` fit to 0.045 px (mean 0.0005), the 1 + 2 the mechanism gives; with free
  frames three to four fit. In the retained free-frames run both pairs parted in the position sum at tick
  202, below a pixel, with no run-log line differing; in earlier runs of the probe no pair parted. This is
  the record sunny-swan's open point (interpolation off alone still parted): the stroller's steady camera switches
  the same way, after the camera entered the tree.
- **The same combination switched before the camera enters the tree
  (`MP_SET_BEFORE_THE_TREE=1`): the place agrees on every tick across runs**, on free frames and
  fixed ones, and is one step of `6 * delta` a tick to 0.000003 px at the suite's pace and exactly at the
  real tick.
- **Every frame the same delta (`--fixed-fps 60`): all four combinations agree on every tick of every
  pair.** The only outside input to the camera's place is the frame loop's timing.
- With interpolation on and smoothing on, the tick's place at the real tick fits two steps of
  `6 * delta` best (1.4 px mean, 5.3 px for one, 3.6 px for three): one step on the tick plus one for her
  own move, roughly; the fit is not exact and the count is not pinned.

**So the entry's pick is an engine-side one.** The decisions read the camera's own per-tick place, held
once a tick right after the camera's physics step, and no new stepper is written. What it rests on is
the engine's behaviour above (smoothing taken on the tick, with the engine's own FIXME about repeated
asks), and on reading the place right after the camera's step: the place is overwritten by every drawn
frame, so a reader that asks at the top of a later tick gets the interpolated value. The plainer
alternative of stepping a place in the stroller (a law of its own, `1 - (1 - speed * delta)^n`, with n
measured) is a place the project owns instead; it costs a second smoothing to keep in step with the
picture and is not needed.

## Every reader of the drawn view

All the readers marked "view" below ask the one `VisibleView` the manager tells at the top of each
tick (`event_manager.gd:455`, the only call of `look_from()` in `src/`, and the only caller of
`Stroller.view_centre_of()` there). "Moves what she meets" means the decision's answer is a different
thing, place or row; "moves when" means the same thing on another tick, which can still change what she
meets where a clock or a random draw runs between.

| Reader | What it decides | A tick earlier or later |
|---|---|---|
| `EventSpawner.summon_what_has_been_sighted()` (`event_spawner.gd:358`), the fire counted as seen | summons the fire engine, once, and the engine is placed out of the view of that tick (`PendingWarning.on_its_route()`) | when, and the engine's entry with it |
| `EventInstance._would_stand_in_her_view()` (`event_instance.gd:434`, `sees_all` at 442, 450, 455) | a waiting charger's warning starts only with all of his warning picture in sight; a vehicle stops and lets its men out only with itself and every man's raised hand wholly in sight | when, so the distance he charges from |
| `CheckpointController._hut_that_warns()` (`checkpoint_controller.gd:589`, `sees_all` at 616) | which hut's guard warns and comes for her: the farthest whose raised hand is wholly in sight, else the nearest | moves what she meets (which hut, which guard) |
| `SetOffWatch._out_of_sight()` (`set_off_watch.gd:114`, asked from the closure at 91) | a pursuer's warning goes up only while its start is out of sight, asked again when the badge has run | when |
| `EventDirector.due()` and `_sited()` (`event_director.gd:1029`, `1233`; `_send_what_waited()` 1206) | a row sent ahead of her is sent only where a start out of the view exists; where none does it waits, and the turn goes to the next marble a second later | moves what she meets (which row comes next, not only when) |
| `EventDirector._send_the_lessons_dog_walker()` and `_down_the_lessons_street()` (`event_director.gd:1130`, `1165`, reach from the view's centre at 1168) | lesson 3's dog walker comes down its street only when its far end is out of sight and within a reach of the view's centre; asked again each second | moves what she meets (met on its street or not) |
| `PendingWarning.down_her_line()`, `stands_out_of_sight()`, `in_its_lane()`, `on_its_route()`, `along_her_heading()` (`pending_warning.gd:135`, `174`, 210 to 280), asked from `events_ahead.gd:612`, `705`, `738`, `797`, `event_spawner.gd:403`, `happenings.gd:471` | where a cyclist, a loose dog, a patrol, a convoy, the fire engine and day 13's column are created, just outside the view | the place, by about the view's gap (px); a tile when the gap crosses one, then the answer to "may it stand here" |
| `SpawnSiting.start_out_of_sight()` (`spawn_siting.gd:314`) and `WarningBoard.send_from_out_of_sight()` (`warning_board.gd:89`), from `events_ahead.gd:244`, `332` (the pursuer a torn poster sends) and `resistance_director.gd:1273`, `1342`, `1363` (a task's robber, day 13's task guard) | where a pursuer sent at her starts, along a bearing fixed when the badge went up, and whether any start exists | moves what she meets (the start) and when |
| `SpawnSiting.Rule.DRAWING_OFF_THE_VIEW` in `resistance_director.gd` (1109, 1472, 1529, 1566, 1867, 1919, 2456, 3225, 3264, 3345, 3420, 3499), `happenings.gd:244`, `248`, `park_cordon.gd:665` | where a relocated mark, a task's target, a waiting robber or guard, the van and the car, or a park officer may stand, and whether one is taken away now | moves what she meets (where, and whether it is moved or kept) |
| day 13's task guard (`resistance_director.gd:3339`, `3345`) | all his warning in sight: he warns in place; wholly off the view: he is taken away and sent at her from out of sight; between the two: held | moves what she meets (a guard in place or one sent) |
| the chalk mark noticed (`resistance_director.gd:3393`, `_track_sight_and_reposition()`) | `sees()` of the mark for `SEEN_DWELL_SECONDS` sets seen, which stops the mark being moved to the alley mouth when she walks away | moves what she meets (where the mark stands) |
| `PosterWalls._work_the_crews()` (`poster_walls.gd:374`, `EventManager.sees()`) | a crew pastes one sheet every `PASTE_EVERY` seconds while she can see it | when a sheet goes up (and how many she finds) |
| the three hint bubbles (`chalk_mark_watcher.gd:33`, `way_to_park_watcher.gd:46`, `51`, `walk_through_hut_watcher.gd:35`, `43` through `EventManager.doors_in_sight()` at `event_manager.gd:523`) | when a thought bubble is shown | when (what she is told, not what she meets) |
| `DangerEdge` (`danger_edge.gd:111`, `120`) | the screen-edge badge for a thing is up until some of it shows | a pixel: the badge goes off a tick early or late |
| `EncounterWatch` (`encounter_watch.gd:138`, `184`) and the pelican's sighting (`event_spawner.gd:224`) | the page's seen counts | nothing she meets; a counter's tick |

**Not read through the view, and so left on the drawn camera.** The crowd's rule of "out of view" reads
the camera's square (`ScreenCrowdView.camera_square()`, `screen_crowd_view.gd:37`) only where its field
is a stretch (a scene recipe's); a played day measures from her place (`lane_mover.gd:746`), which is
the tick's. `CameraFocus.where()` (`camera_focus.gd:22`) reads the opening shot's camera, not hers.
The drawing gates (`DrawnView.box()`, the events' looks), which scenery pictures are resident
(`SceneryResidency._camera_view()`, `CameraView.shown_by()`) and the loss hold, the opening shot and the
dev cameras decide a picture and nothing else.

**The review's ten.** The fire seen, a vehicle stopping, a charger's warning, the checkpoint guard, a pursuer
setting off, the director's sited-or-waits, lesson 3's dog walker, day 13's task guard, the chalk mark
and the poster crews are all readers, as listed. It missed: the creation places of every row that
arrives from out of sight (a cyclist, a dog, a patrol, a convoy, the fire engine, the column); the
resistance's placements and removals "off the view" (a dozen sites in `ResistanceDirector`, two in
`ResistanceHappenings`, one in `ParkCordon`); the pursuers' starts through `start_out_of_sight()`; the
three hint bubbles; the screen-edge badge; the page's counters.

## Left open

- Whether the pick (the camera's own per-tick place) is the player's to accept is the entry's
  question; it stays "proposed, not asked for" (inbox #1831 in dotted-raven).
- The number of smoothing steps on the tick with interpolation on is fitted at two, not exactly.
- Whether the steady camera should be switched before it enters the tree: it keeps smoothing off, which
  agrees either way, so it needs nothing; a smoothing-on, interpolation-off camera does.
