# misty-penguin — The decisions read the camera per-tick place, the picture keeps its easing · 2026-12-01

The entry misty-penguin (the record 2026-12-01-misty-penguin measured it) asked that the yes-or-no
decisions about what she can see read the engine camera's own place on the tick instead of the drawn
camera's, which every drawn frame overwrites with a value between two ticks. Built as the orchestrator's
pick, open to overturn (inbox #1831 in dotted-raven); the player's ask behind it, that a street holds the
same events whatever her path (inbox #1268 in olive-ferret), names no place the sight tests read.

## What was built

- `CameraTickPlace` (`src/player/camera_tick_place.gd`), a node that is the stroller's child after the
  `Camera2D`, so it runs right after the camera's physics step in the same tick, and holds the camera's
  `get_screen_center_position()` once a tick. No law and no stepper: it reports what the engine's step made.
  A camera that is not current has no screen centre, so its transform is the answer there (the fallback
  `tests/test_camera_start.gd` holds). `Stroller.reset_at()` holds the place the camera is about to stand
  at (her place plus the camera's offset), since `reset_smoothing()` leaves the screen centre stale until the
  next step.
- The seam follows `CrowdFocus`: `ViewFocus` (`src/world/view_focus.gd`, `where()`), `StrollerViewFocus`
  (the game's) and `tests/fake_view_focus.gd` (a fixed point for a rig). `EventManager.use_view_focus()`
  hands it in, `main` hands it where it hands the events her; `EventManager._look_through_the_camera()` reads
  it, and falls back to `Stroller.view_centre_of()` where none is handed (a rig with no focus source).
- **The margin** is `VisibleView.TICK_MARGIN` (8 px a side), carried by a view told from a tick's place
  (`look_from()`) and read through `VisibleView.placement_view()`: `SpawnSiting._whole_view()` (the
  `OFF_THE_VIEW` and `DRAWING_OFF_THE_VIEW` rules, `on_the_view()`, `draws_on_the_view()`) and
  `SpawnSiting.seen_from()` (the `OUT_OF_SIGHT` rule and every placement just out of sight) both ask it,
  so there is one helper and no place measured against the bare tick view. A view a rig chose (`look()`,
  `around()`) carries none, which keeps every placement fingerprint probe equal.
- `tests/test_repeatable_day.gd` no longer hands the steady camera: the walks run the camera as the game
  draws it, the second walk's every third frame held 15 ms, and the suite holds that the drawn cameras part
  while her place and every event's place agree on every tick, and that the events look from the place held on
  the tick before theirs.

## What was measured

(`docs/evidence/misty-penguin-steady-decisions-2026-12-01/`.)

- **Before the change** the repeatable-day suite fails at tick 156 (the loose dog's sending-in, one run-log line
  reading 410px against 411px); after, the three walks of the probe agree on every tick, view, events and run log.
- **The margin**: the drawn camera stands at most 5.7 px from the view a decision read at the game's own pace
  (a tick of her top speed is 5.6 px with the look-ahead's travel on top), 8 px is half again that. At the suites'
  pace (`Engine.time_scale` 4) it is 25 to 34 px, which is a pace the margin is not for. A slow machine that
  draws one frame after several ticks is not measured (the probe takes one tick a frame); by construction the drawn
  camera is between the last two tick places, so the gap stays one tick of travel.
- **The order**: the events run before her in the tick (the city is built before her and enters the tree first), so the
  decisions read the place the camera held on the tick before; the margin is for that, and
  `tests/test_repeatable_day.gd` and `tests/test_camera_tick_place.gd` hold it.
- **A plain (headless, steady camera) run reads the same place as before and places a thing sent in 8 px further out**:
  the five placement fingerprint probes (which tell their views with no margin) print the same lines, and the headless
  route runs of days 6 and 10 write the same run logs, but `tests/test_route_rig.gd`'s golden walk of day 6 on run
  seed 4 parts from main's at sample 18 of 40 because an arrival stands a margin further out (with the margin 0 the
  golden holds), and carries a new golden. A windowed run reads the tick's place where it read the drawn camera's, so
  a decision near the view's edge can fall a tick apart from main; main's own two windowed runs part there, so
  nothing line-for-line can be listed.

## The steady camera

`Stroller.use_a_steady_camera()` and `--steady-camera` stay: a camera with smoothing off agrees across runs
however it is switched, so it needs no switch before it enters the tree, and a screen can still show what a
headless run plays. The entry's wish to remove them is not taken: nothing needed it removed, and the scene
recipe's headless walk still asks for the drawn camera back (`use_a_steady_camera(false)`). A camera with
smoothing on and interpolation off, switched after it enters the tree, would still follow the frame loop
(the record misty-penguin); nothing builds one.

## The margin's size

12 px was built first (twice the measured 5.7 px) and refused by `tests/test_tutorial_dog_walkers.gd`: lesson (3)'s dog
walker is sent from the far end of its street only while that end is out of sight, a window a block's length leaves
narrow, and the grown view closes it on twelve of the suite's seeds. 8 and 6 px pass; 8 is a half again the measured gap.
A full reversal of the look-ahead (46 px, eased by a tenth a tick: 9 px a tick) on top of top speed (5.6 px) would stand
about 15 px off, which the probe's walk does not reach: a thing placed that tick can show a few px at the edge. The
alternative that closes that, a bigger margin and the lesson's window widened to match, is the player's to ask for.

## Picks, open to overturn

- The orchestrator's pick itself: the camera's per-tick place, not a place the stroller steps itself and not
  the drawn view kept for the decisions (inbox #1831 in dotted-raven).
- The margin (8 px, see above) lives on the view (`placement_view()`) rather than in `SpawnSiting`, 8 px, so rigs with an exact
  view are unaffected.
- The badge, the hint bubbles and the page's counters read the same view and move with it; two views, the
  badge and bubbles on the drawn one, would break "the one answer" (`VisibleView`'s header, inbox #581 in
  feathery-lynx).
- `use_a_steady_camera()` and `--steady-camera` stay.

## Left open

- A multi-tick frame (a slow machine) is not measured against the margin.
- Whether the number of smoothing steps on the tick is exact is not pinned (the record misty-penguin).
