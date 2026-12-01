# misty-penguin steady decisions: what was measured, 2026-12-01

**Question.** Do the decisions about what she can see, read from the place her camera held on the tick
(`StrollerViewFocus`, `CameraTickPlace`), agree across runs on every tick with the camera drawn eased and
physics-interpolated; is the margin (`VisibleView.margin_after()` of the camera's travel) enough on every drawn frame; and is a plain run unchanged where
the camera is steady?

**Source.** Base: `origin/main` at 19b8e133d. Change: the commit that carries this folder, on branch
`feature-misty-penguin-steady-decisions`. Engine: Godot 4.7.2 headless through `tools/test.sh`. Machine:
`tools/machine-quiet.py` before the probe runs: `load 1.84 on 8 cores (0.23 per core); memory pressure normal, 74% free | top CPU: claude 8%, uv 5%, zsh 3%, WindowServer 3%, Terminal 2% | quiet`. The fingerprint and route
runs ran while other agents' Godot processes used the machine (`machine-quiet.py` said BUSY, load 2.9 to 3.1 on
8 cores); what is measured is places and run-log lines, not times.

## Probe: `tests/probes/misty_penguin_camera_places.gd`

Day 8, run seed 777, city seed 4242, 3 walks, 400 ticks, smoothing on and interpolation on. Rerun:
`MP_ONLY_ON_ON=1 MP_FAST=4 tools/test.sh probes/misty_penguin_camera_places.gd` (`MP_DRAWN_VIEW=1` leaves the
manager reading the drawn camera as it stands, the reader before the change; `MP_FAST=1` is the game's real
pace, one tick of 1/30 s a frame).

### Before the change: the manager reads the drawn camera (`MP_DRAWN_VIEW=1`, `MP_FAST=4`)

```
CAMPROBE event smoothing=on interpolation=on run 0 vs 1 | first apart tick 156 | her (2131.824, 1520.0) vs (2131.824, 1520.0) | (1163055, 1077571) 429 vs (1163054, 1077571) 429
CAMPROBE trace smoothing=on interpolation=on run 0 vs 1 | lines 7 vs 7 | first differing line -1 (written by tick -1) | - || -
CAMPROBE event smoothing=on interpolation=on run 0 vs 2 | first apart tick 156 | her (2131.824, 1520.0) vs (2131.824, 1520.0) | (1163055, 1077571) 429 vs (1163054.0, 1077571) 429
CAMPROBE trace smoothing=on interpolation=on run 0 vs 2 | lines 7 vs 7 | first differing line 0 (written by tick 156) | ahead loose_dog comes at her from 410px in front of her at (67,47), unannounced || ahead loose_dog comes at her from 411px in front of her at (67,47), unannounced
CAMPROBE margin smoothing=on interpolation=on run 0 | the drawn camera stands at most 31.27 px (x) and 28.573 px (y) from the view the decisions read
CAMPROBE margin smoothing=on interpolation=on run 1 | the drawn camera stands at most 34.146 px (x) and 25.371 px (y) from the view the decisions read
CAMPROBE margin smoothing=on interpolation=on run 2 | the drawn camera stands at most 31.284 px (x) and 28.42 px (y) from the view the decisions read
```

The walks part at tick 156, the loose dog's sending-in: one run-log line reads 410px against 411px.

### After the change: the manager reads the place the camera held on the tick (`MP_FAST=4`)

```
CAMPROBE view smoothing=on interpolation=on run 0 vs 1 | first apart none in 400 ticks | largest gap 0.0 px
CAMPROBE event smoothing=on interpolation=on run 0 vs 1 | first apart tick -1 | her - vs - | - vs -
CAMPROBE trace smoothing=on interpolation=on run 0 vs 1 | lines 7 vs 7 | first differing line -1 (written by tick -1) | - || -
CAMPROBE view smoothing=on interpolation=on run 0 vs 2 | first apart none in 400 ticks | largest gap 0.0 px
CAMPROBE event smoothing=on interpolation=on run 0 vs 2 | first apart tick -1 | her - vs - | - vs -
CAMPROBE trace smoothing=on interpolation=on run 0 vs 2 | lines 7 vs 7 | first differing line -1 (written by tick -1) | - || -
CAMPROBE margin smoothing=on interpolation=on run 0 | the drawn camera stands at most 25.438 px (x) and 24.085 px (y) from the view the decisions read
CAMPROBE margin smoothing=on interpolation=on run 1 | the drawn camera stands at most 26.788 px (x) and 27.979 px (y) from the view the decisions read
CAMPROBE margin smoothing=on interpolation=on run 2 | the drawn camera stands at most 25.283 px (x) and 24.552 px (y) from the view the decisions read
```

No pair parts on any tick, in the view, her place, any event's place or the run log's lines.

## The margin: every drawn frame of the walks that move the camera most (`tests/test_camera_view_gap.gd`)

The probe above samples one frame a tick, which cannot see the largest gap: the drawn camera is not between the
last two tick places but on the line through them, about 0.45 of a tick *ahead* of the later, so up to about 1.45
ticks of travel past the place a tick's decisions read (the first review of this pull request, at f141f915, measured
8.1 px on a steady run, 9 to 9.7 px reversing, 10.9 px dodging and 17.6 to 21 px in the camera's ease onto a hut,
against a margin of 8 px). The second review, at f42c91c7, found a margin of the last tick's travel alone lagged a
camera that speeds up: the release of an ease by up to 3.6 px, the first ticks after a day's start by 0.9 to 1.2 px. The margin is now `VisibleView.margin_after(travel, growth)` of the
camera's last tick (`CameraTickPlace.margin()`): 1.5 times the travel plus twice how much it grew on the tick, and
5 px (the look-ahead's first step from rest, 4.6 px), and a day's start holds the look-ahead's first step as its
travel (`Stroller.reset_at()`).

`tests/test_camera_view_gap.gd` drives the stroller scene (no city) through fourteen walks, a reader before her in the
tree reading the focus once a tick as the events do, and checks the camera's rendered place on every drawn frame
(about 286 frames over 60 ticks a walk) against the place read plus the margin read with it: a steady walk and run, a
run reversed and turned a quarter, dodges every nine and every three ticks, the ease onto a hut 200 x 120 px off
with her walking on, the release from huts 200 x 120 px off with her standing and running, a checkpoint's own moves (an ease onto a door 40 x 20 px off and,
let out 30 x 15 px on, back onto her) standing, walking and running, and a day's start with her standing and running (counted from the tick after the reset, since the reset tick's own decisions came
before it). Rerun: `tools/test.sh test_camera_view_gap.gd` (`GAP` lines). Machine at the run: `top CPU: Godot [godot] 36%, loginwindow 8%, claude 8%, python3 7%, WindowServer 5% | quiet`.

```
GAP walk | worst 5.95 px with a travel of 4.75 px (a factor of 0.20 of travel, 0.00 of growth beyond it) | frames 286 over 60 ticks
GAP run | worst 9.27 px with a travel of 6.90 px (a factor of 0.62 of travel, 0.00 of growth beyond it) | frames 286 over 60 ticks
GAP reversal | worst 9.83 px with a travel of 7.53 px (a factor of 0.64 of travel, 0.00 of growth beyond it) | frames 286 over 60 ticks
GAP turn | worst 9.27 px with a travel of 6.90 px (a factor of 0.62 of travel, 0.00 of growth beyond it) | frames 286 over 60 ticks
GAP dodges | worst 9.99 px with a travel of 8.04 px (a factor of 0.62 of travel, 0.00 of growth beyond it) | frames 285 over 60 ticks
GAP dodges_quick | worst 3.86 px with a travel of 2.61 px (a factor of 0.00 of travel, 0.00 of growth beyond it) | frames 286 over 60 ticks
GAP ease | worst 16.57 px with a travel of 20.08 px (a factor of 0.61 of travel, 0.00 of growth beyond it) | frames 286 over 60 ticks
GAP release_standing | worst 19.97 px with a travel of 22.87 px (a factor of 0.73 of travel, 0.00 of growth beyond it) | frames 286 over 60 ticks
GAP release_running | worst 16.99 px with a travel of 20.42 px (a factor of 0.66 of travel, 0.00 of growth beyond it) | frames 285 over 60 ticks
GAP checkpoint_standing | worst 4.60 px with a travel of 0.00 px (a factor of 0.00 of travel, 0.00 of growth beyond it) | frames 287 over 60 ticks
GAP checkpoint_walking | worst 11.01 px with a travel of 10.94 px (a factor of 0.57 of travel, 0.00 of growth beyond it) | frames 286 over 60 ticks
GAP checkpoint_running | worst 20.88 px with a travel of 20.78 px (a factor of 0.82 of travel, 0.00 of growth beyond it) | frames 286 over 60 ticks
GAP reset_standing | worst 3.73 px with a travel of 4.14 px (a factor of 0.00 of travel, 0.00 of growth beyond it) | frames 282 over 60 ticks
GAP reset_running | worst 9.27 px with a travel of 6.90 px (a factor of 0.62 of travel, 0.00 of growth beyond it) | frames 281 over 60 ticks
```

`a factor of` is the largest, over every frame with a travel of a px or more, of (the gap less the 5 px floor) over the
last tick's travel; `of growth beyond it` is the largest of (the gap less the floor and 1.5 times the travel) over the
growth in travel. The law's 1.5 times the travel and twice the growth, with the floor, holds every frame of every walk
(no `FAIL` line). **The camera is moved as the game moves it**: the focus, the release and the reset are made inside the physics tick, after the reader and before her (`CameraMoves` in the suite), as the checkpoint door does from the events' last step; an earlier version of the suite made them between ticks, an order the game does not have, and told an ease's first step ahead (`expect_a_step()`) for it, which no decision read: removed. The 5 px floor covers an ease's first step from a standing camera at a checkpoint's distances. A walk's margin is about 12 px, a run's about
15, the ease's several times that, so for the half second of an ease nothing is placed near the edge.

**Lesson (3)'s dog walker** is sent from the far end of its street only while that end is out of sight, a window about
a hundred px wide less the margin on her approach. After a try that found no room it was asked again every second,
which she crosses at a run (168 px/s) inside: `tests/test_tutorial_dog_walkers.gd`, which now walks the route at
both paces (`tests/tutorial_walk_rig.gd`, its `speed`), failed twelve seeds of its running walk (4555, 5150, 5163, 5176,
5189, 5202, 5215, 5228, 5280, 5293, 71717 and 72172) at the second review's margin and again at this head's law with the
retry still a second: the walker was met on the way out but not on lesson (3)'s street. The send has its own retry,
`EventDirector.LESSON_SEND_RETRY`, a fifth of a second of walking, and the suite passes at both paces (97 checks, 0 failures).
The rig's focus hands the events `margin_after()` of the follow camera's travel and growth in the game's ticks.

Not measured: a slow machine that draws one frame after several ticks (the walks take a frame whenever the engine
draws one, ticks at the game's own 30 a second, so frames come faster than ticks here, not slower).

## A plain run: the decisions read the same place; a thing sent in stands a margin further out

A headless run plays the steady camera (smoothing and interpolation off), whose place at the top of a tick is the
place it held after the last tick's step, so the decisions read the same place as before. What differs from main
in the game is the margin: the view the focus tells is placed against grown by the camera's margin (about 12 px
walking, 15 px running), so a thing sent in just out of sight stands that much further out than on main. The rigs
that hand no view focus (`tests/test_route_rig.gd` among them) read the margin 0 they always had: its golden walk
is main's. `tests/tutorial_walk_rig.gd` hands a focus with the follow camera's margin, and
`tests/test_tutorial_dog_walkers.gd` passes.

- The five placement fingerprint probes (`tests/probes/{placement,director_placement,cordon_placement,trap_arrival,unit_draw}_fingerprint.gd`),
  run on the base and on the change at f141f915, print the same lines (15045, 2359, 21609, 1035 and 10717 lines;
  `diff` empty on each). They tell their views with `look()`/`around()`, which carry no margin, and read no
  camera: they show the dawn's plan, a unit's draw and the directors' picks are the seed's and untouched. The
  margin has since become a function of the camera's travel and changes nothing they tell.
- Headless route runs (`godot --headless --path . -- --seed 4242 --day N --route mark,task,calm,home --day-length 90`)
  on days 6 and 10, base against the change at f141f915 (a margin of a constant 8 px): the run logs, less the header
  line and the texture timing lines, are equal (11 and 15 lines; the rig's wall-clock limit ends the run early, so
  the logs are short and say little). The margin has changed twice since;
  the same two runs at this head (f42c91c75 plus this change's working tree, a margin of 1.5 times the travel plus twice
  its growth and 5 px, against main at 879b455fb, both with the rig's own wall-clock limit of 105 s ending the run) give
  run logs equal to main's, less the header line: 10 lines on day 6 and 14 on day 10. They are short, so they say
  little: the limit is the wall clock's, and a run that ends early reaches few of the places a thing is sent in.

A windowed run reads a different place than before (the tick's, not the drawn camera's), so a decision near the
view's edge can fall a tick apart from main. Windowed walks cannot be compared line for line against main: main's own
two runs part there (above).