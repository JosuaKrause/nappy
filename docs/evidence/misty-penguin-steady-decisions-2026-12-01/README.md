# misty-penguin steady decisions: what was measured, 2026-12-01

**Question.** Do the decisions about what she can see, read from the place her camera held on the tick
(`StrollerViewFocus`, `CameraTickPlace`), agree across runs on every tick with the camera drawn eased and
physics-interpolated; is the margin `VisibleView.TICK_MARGIN` (8 px) enough; and is a plain run unchanged where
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

### The margin at the game's own pace (`MP_FAST=1`)

```
CAMPROBE margin smoothing=on interpolation=on run 0 | the drawn camera stands at most 4.464 px (x) and 5.428 px (y) from the view the decisions read
CAMPROBE margin smoothing=on interpolation=on run 1 | the drawn camera stands at most 4.483 px (x) and 5.645 px (y) from the view the decisions read
CAMPROBE margin smoothing=on interpolation=on run 2 | the drawn camera stands at most 4.446 px (x) and 5.604 px (y) from the view the decisions read
```

The drawn camera stands at most 5.7 px from the view a decision read, on this walk; `TICK_MARGIN` is 8 px (12 px was tried and refused: `tests/test_tutorial_dog_walkers.gd` then stops meeting lesson (3)'s dog walker on 12 of its seeds, since it is sent from the far end of its street only while that end is out of sight; 8 and 6 px pass it). A worst case the walk does not reach, a full reversal of the look-ahead (46 px, eased by a tenth a tick, 9 px a tick) on top of top speed (5.6 px), is about 15 px; the walk the probe takes has no reversal. At
`MP_FAST=4` (the suites' pace, a tick covering four times the travel) the gap is 25 to 34 px: the margin is for the
game's own tick. The probe walks one tick a frame (`Engine.max_physics_steps_per_frame = 1`), so a slow machine that
draws one frame after several ticks is **not** measured here.

## A plain run: the decisions read the same place, placing a thing out of sight stands 8 px further out

A headless run plays the steady camera (smoothing and interpolation off), whose place at the top of a tick is the
place it held after the last tick's step, so the decisions read the same place as before. What differs from main
is the margin: a view told from a tick's place is placed against grown by `TICK_MARGIN`, so a thing sent in just out
of sight stands 8 px further out than on main. `tests/test_route_rig.gd`'s golden walk of day 6 on run seed 4 (her
place every 10 ticks over 400) parts from main's at sample 18 for that reason alone (with `TICK_MARGIN` 0 the
suite passes on the unchanged golden), and carries a new golden.

- The five placement fingerprint probes (`tests/probes/{placement,director_placement,cordon_placement,trap_arrival,unit_draw}_fingerprint.gd`),
  run on the base and on the change, print the same lines (15045, 2359, 21609, 1035 and 10717 lines; `diff` empty on each).
- The fingerprint probes tell their views with `look()`/`around()`, which carry no margin, so they read no camera and no
  margin: they show the dawn's plan, a unit's draw and the directors' picks are the seed's and untouched.
- Headless route runs (`godot --headless --path . -- --seed 4242 --day N --route mark,task,calm,home --day-length 90`)
  on days 6 and 10, base and change: the run logs, less the header line and the texture timing lines, are equal (11
  and 15 lines; the rig's wall-clock limit ends the run early, so the logs are short).

A windowed run reads a different place than before (the tick's, not the drawn camera's), so a decision near the
view's edge can fall a tick apart from main. Windowed walks cannot be compared line for line against main: main's own
two runs part there (above).
