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
ticks of travel past the place a tick's decisions read (the review of this pull request at f141f915 measured 8.1 px
on a steady run, 9 to 9.7 px reversing, 10.9 px dodging and 17.6 to 21 px in the camera's ease onto a hut, against
a margin of 8 px). The margin is now `VisibleView.margin_after()` of the camera's travel on its last tick
(`CameraTickPlace.margin()`): 1.5 times it and 2 px. `tests/test_camera_view_gap.gd` drives the stroller scene
(no city) through a walk, a run, a run reversed, a run turned a quarter, dodges every nine ticks and the ease onto
a hut and back, a reader before her in the tree reading the focus once a tick as the events do, and checks the
camera's rendered place on every drawn frame (about 286 frames over 60 ticks a walk) against the place read plus the
margin read with it. Rerun: `tools/test.sh test_camera_view_gap.gd` (`GAP` lines). Machine: `top CPU: Godot [godot] 100%, Godot [godot] 99%, uv 8%, claude 6%, WindowServer 4% | Godot processes in the top: 199% CPU together | BUSY: CPU load 3.82 on 8 cores is 0.48 per core, above 0.25; memory pressure is warning (level 2), above level 1`
(other agents' Godot processes were running: places and not times are measured).

```
GAP walk | worst 5.95 px with a travel of 4.75 px (a factor of 0.83), margin 9.13 px there | frames 286 over 60 ticks
GAP run | worst 9.27 px with a travel of 6.90 px (a factor of 1.09), margin 12.35 px there | frames 286 over 60 ticks
GAP reversal | worst 9.83 px with a travel of 7.53 px (a factor of 1.08), margin 13.29 px there | frames 286 over 60 ticks
GAP turn | worst 9.27 px with a travel of 6.90 px (a factor of 1.08), margin 12.35 px there | frames 260 over 60 ticks
GAP dodges | worst 9.99 px with a travel of 8.04 px (a factor of 1.14), margin 14.06 px there | frames 270 over 60 ticks
GAP ease | worst 16.48 px with a travel of 20.01 px (a factor of 1.21), margin 32.02 px there | frames 286 over 60 ticks
```

`a factor of` is the largest, over every frame with a travel of a px or more, of (the gap less the 2 px floor) over
the last tick's travel; the law uses 1.5, a quarter to a half more than any walk needed (0.8 to 1.2). With the
factor at 0.5 the suite fails every walk (1.6 to 4.8 px past the margin). A walk's margin is 7 to 9 px at the start
(her look-ahead easing in) and about 7 px steadily; a run about 10 px; the ease about 32 px, so for that half
second nothing is placed near the edge.

**Lesson (3)'s dog walker** is sent from the far end of its street only while that end is out of sight. A constant
margin of 10 px or more closes that window on twelve of `tests/test_tutorial_dog_walkers.gd`'s seeds (the review
measured 10, 11 and 12 px; widening `EventDirector._lesson_walker_reach()` by the margin does not open it, the
tutorial street's far end standing within 9 to 10 px of the tick view's edge). A margin that follows the camera's
travel is the walk's, and the suite passes: its rig hands the events a view focus whose margin is
`margin_after()` of the follow camera's travel in the game's ticks (`tests/tutorial_walk_rig.gd`).

Not measured: a slow machine that draws one frame after several ticks (the walks take a frame whenever the engine
draws one, ticks at the game's own 30 a second, so frames come faster than ticks here, not slower).

## A plain run: the decisions read the same place; a thing sent in stands a margin further out

A headless run plays the steady camera (smoothing and interpolation off), whose place at the top of a tick is the
place it held after the last tick's step, so the decisions read the same place as before. What differs from main
in the game is the margin: the view the focus tells is placed against grown by the camera's margin (about 7 px
walking, 10 px running), so a thing sent in just out of sight stands that much further out than on main. The rigs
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
  the logs are short and say little). Not rerun at this head.

A windowed run reads a different place than before (the tick's, not the drawn camera's), so a decision near the
view's edge can fall a tick apart from main. Windowed walks cannot be compared line for line against main: main's own
two runs part there (above).
