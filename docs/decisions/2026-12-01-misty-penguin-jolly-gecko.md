# misty-penguin — The decisions read the camera per-tick place, the picture keeps its easing · 2026-12-01

The entry misty-penguin (the record misty-penguin measured it) asked that the yes-or-no
decisions about what she can see read the engine camera's own place on the tick instead of the drawn
camera's, which every drawn frame overwrites with a value between two ticks. Built as the orchestrator's
pick, open to overturn (inbox #1831 in dotted-raven); the player's ask behind it, that a street holds the
same events whatever her path (inbox #1268 in olive-ferret), names no place the sight tests read, and the
margin below rests on "I don't want any pop in" (olive-hedgehog #598).

## What was built

- `CameraTickPlace` (`src/player/camera_tick_place.gd`), a node that is the stroller's child after the
  `Camera2D`, so it runs right after the camera's physics step in the same tick. It holds the camera's
  `get_screen_center_position()` once a tick, how far the camera travelled on that tick and how much that grew, and
  answers the margin (`margin()`). No law of the camera's own: it reports what the engine's step made. A camera that is not
  current has no screen centre, so its transform is the answer there (the fallback `tests/test_camera_start.gd`
  holds). `Stroller.reset_at()` asks the camera for its place after `force_update_scroll()`, so a camera with
  limits (an interior's room) answers clamped, and holds it with the look-ahead's first step as its travel.
- The seam follows `CrowdFocus`: `ViewFocus` (`src/world/view_focus.gd`, `where()` and `margin()`),
  `StrollerViewFocus` (the game's) and `tests/fake_view_focus.gd` (a place and a margin a check sets).
  `EventManager.use_view_focus()` hands it in and `main` hands it where it hands the events her;
  `EventManager._look_through_the_camera()` reads it. With none handed the manager reads
  `Stroller.view_centre_of()` and no margin: only a rig gets that (the game always hands one), and the rigs' views
  are the picture's own.
- **The margin** is a reading of the camera's own motion: `VisibleView.margin_after(travel, growth)` is 1.5 times
  the camera's travel on its last tick plus twice its growth (how much further the last tick went than the one
  before), and 5 px, per side. A view told with it (`look_from(centre, margin)`) is placed
  against grown by it (`VisibleView.placement_view()`), and `SpawnSiting._whole_view()` (`OFF_THE_VIEW`,
  `DRAWING_OFF_THE_VIEW`, `on_the_view()`, `draws_on_the_view()`) and `SpawnSiting.seen_from()` (`OUT_OF_SIGHT`
  and every placement just out of sight) both ask it, so one helper serves both and no place measures against
  the bare tick view. Lesson (3)'s dog walker is asked again every `EventDirector.LESSON_SEND_RETRY` (a fifth of
  a second of walking) rather than every second. A view a rig chose (`look()`, `around()`) carries none, which keeps every placement
  fingerprint probe equal.
- `tests/test_repeatable_day.gd` no longer hands the steady camera: the walks run the camera as the game
  draws it, the second walk's every third frame held 15 ms, and the suite holds that the drawn cameras part
  while her place and every event's place agree on every tick, and that the events look from the place held on
  the tick before theirs. `tests/test_camera_view_gap.gd` holds that the drawn camera stays within the margin on
  every drawn frame of a walk, a run, a reversal, a quarter turn, dodges every nine and every three ticks, the ease
  onto a hut and its release with her standing and running, a checkpoint's moves at its own distances (a door 40 x 20 px
  off, her let out 30 x 15 px on) standing, walking and running, and a day's start, each camera move made inside the
  physics tick after the events' read and before her step, the order the game's checkpoint door has.

## What was measured

(`docs/evidence/misty-penguin-steady-decisions-2026-12-01/`.)

- **Before the change** the repeatable-day suite fails at tick 156 (the loose dog's sending-in, one run-log line
  reading 410px against 411px); after, the three walks of the probe agree on every tick, view, events and run log.
- **The drawn camera is not between the last two tick places.** It is drawn on the line through them, about 0.45 of
  a tick ahead of the later, so up to about 1.45 ticks of travel past the place a tick's decisions read. A probe that
  takes one frame a tick missed this and measured 5.7 px; with every frame sampled the gap is 8.1 px on a steady run,
  9 to 11 px reversing and dodging, and 17 to 21 px in the camera's ease onto a hut (the review at f141f915, and
  `tests/test_camera_view_gap.gd`). A constant margin to cover a run and the ease would be 20 px or more.
- **The margin that follows the travel** (the second review, at f42c91c7, found it lagged a camera that speeds up):
  a camera that starts from standstill or whose travel grows tick on tick (the ease's smoothstep goes as the square
  of its time, so the next tick's travel is the last one's and twice its growth beyond it) outran the last tick's
  travel alone, by up to 2.6 px in the release of a hut 200 x 120 px off with her standing, and in the first tick after a day's start and after an ease's arrival, where the look-ahead
  steps in from rest (4.6 px). The law now counts the growth twice and keeps a 5 px floor, which covers that step and an
  ease's first step from a standing camera at a checkpoint's distances (tens of px, under a pixel on the first tick).
  An earlier build told an ease's first step ahead (`expect_a_step()`); the game calls the ease after the events have
  read the view in that tick and the stroller's step holds the place before any later read, so nothing read it, and
  its suite called the move between ticks, an order the game does not have: it is removed. Held on every drawn frame
  (about 286 a walk) by `tests/test_camera_view_gap.gd` over fourteen walks, the camera moved in the game's order: no
  walk goes past its margin; the worst needed 0.2 to 0.8 times the travel above the floor. A walk's margin is about 12 px,
  a run's about 15, an ease's several times that.
- **Lesson (3)'s dog walker** is sent from the far end of its street only while that end is out of sight, a window
  about a hundred px wide less the margin on her approach. It was asked again every second (`SENT_RETRY`) after a
  try that found no room, which she crosses at a run (168 px/s) inside: with a running margin the suite, now walking
  the route at both paces, failed twelve seeds (the walker met elsewhere, never on lesson (3)'s street), as the
  second review found; main's zero margin passes, since its window is wider than a second's run. The send has its
  own retry, a fifth of a second, which keeps the window at any pace and the walker out of sight. Picked over a
  walker that starts beyond the far end by the margin: the far end is the street's own end, the sidewalk past it
  may be a T or a calm zone with none; and over a look-ahead that sends earlier, which the reach caps. With the
  retry at a second the running walk fails the same twelve seeds under the final law too.
- **The order**: the events run before her in the tick (the city is built before her and enters the tree first), so the
  decisions read the place the camera held on the tick before; the margin is read with it.
  `tests/test_repeatable_day.gd` and `tests/test_camera_tick_place.gd` hold it.
- **A plain (headless, steady camera) run reads the same place as before and places a thing sent in a margin
  further out**: the five placement fingerprint probes (which tell their views with no margin) print the same lines,
  and a rig with no focus keeps the margin 0 it had (`tests/test_route_rig.gd`'s golden is main's). A windowed run
  reads the tick's place where it read the drawn camera's, so a decision near the view's edge can fall a tick apart
  from main; main's own two windowed runs part there, so nothing line-for-line can be listed.

## The steady camera

`Stroller.use_a_steady_camera()` and `--steady-camera` stay: a camera with smoothing off agrees across runs
however it is switched, so it needs no switch before it enters the tree, and a screen can still show what a
headless run plays. The entry's wish to remove them is not taken: nothing needed it removed, and the scene
recipe's headless walk still asks for the drawn camera back (`use_a_steady_camera(false)`). A camera with
smoothing on and interpolation off, switched after it enters the tree, would still follow the frame loop
(the record misty-penguin); nothing builds one.

## Picks, open to overturn

- The orchestrator's pick itself: the camera's per-tick place, not a place the stroller steps itself and not
  the drawn view kept for the decisions (inbox #1831 in dotted-raven).
- The margin's law, 1.5 times the last tick's travel plus twice its growth and 5 px, and lesson (3)'s own retry of a fifth of a second, the orchestrator's pick on the reviews' findings; it
  lives on the view (`placement_view()`) rather than in `SpawnSiting`, so rigs with an exact view are unaffected.
- The badge, the hint bubbles and the page's counters read the same view and move with it; two views, the
  badge and bubbles on the drawn one, would break "the one answer" (`VisibleView`'s header, inbox #581 in
  feathery-lynx).
- `use_a_steady_camera()` and `--steady-camera` stay.
- The manager's fallback with no focus (the camera as it stands, no margin) stays for rigs rather than a required
  focus, since every rig that ticks the events would then need one and the game builds none without.

## Left open

- A slow machine that draws one frame after several ticks is not measured against the margin; the walks are
  sampled at the game's own tick rate with frames coming faster than ticks.
- Whether the number of smoothing steps on the tick is exact is not pinned (the record misty-penguin).
