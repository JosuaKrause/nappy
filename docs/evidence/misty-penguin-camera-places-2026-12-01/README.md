# The camera's place across two runs — evidence for misty-penguin's first item

The game ticks 30 times a second (`project.godot`, `physics_ticks_per_second`). The probe's default
pace is the suite's: one tick a frame at `Engine.time_scale` 4, so a tick's delta is 4/30 s; `MP_FAST=1`
runs the real tick (1/30 s). `--fixed-fps 60` draws two frames a tick at the real tick.

**Claim.**
- With the camera's physics interpolation on, as the game ships it, the camera's place **read right
  after its own physics step** (by a node that runs after the camera in the same tick, `AfterTheCamera`)
  agrees across two runs on every tick, on free frames and on fixed ones, with smoothing on or off
  (`tickplace` lines: 0 of 360 ticks differ). The same camera's `get_screen_center_position()` read at
  the top of a tick, after a frame has run, differs on every tick (up to 20 px at the suite's pace,
  2.0 px at the real tick), and the pairs part at the loose dog's sending-in (ticks 156 to 158).
- With interpolation off and smoothing on, the camera agrees across runs only when the mode is set
  **before the camera enters the tree** (`MP_SET_BEFORE_THE_TREE=1`; it then takes one step of
  `6 * delta` a tick, to 0.000003 px). Set after, as `Stroller._apply_the_camera_mode()` does, the engine
  keeps taking a smoothing step on every drawn frame besides the one on the tick (the reviewer's reading
  of Godot 4.7.2's `camera_2d.cpp`, bearing out in the `model` lines: 3 steps a tick at two frames a
  tick, 3 to 4 with frames as they come), so the place follows the frame loop: it differs by up to 0.1 px
  at the suite's pace and up to 1.4 px at the real tick, and in the retained free-frames run both pairs
  parted in the position sum from tick 202 (below a pixel; no run-log line differed).
- With every frame the same delta (`--fixed-fps 60`) every combination agrees on every tick.

**Limits.** One city seed (4242), one run seed (777), one day (8), 400 ticks, three walks per
combination compared with the first, on a busy machine (`machine-quiet.txt`: CPU load 0.28 to 0.49 a
core on 8 cores, above the 0.25 the tool calls quiet; no run was waited for). The engine's source is
not in the repository; the mechanism is the reviewer's reading of `camera_2d.cpp` and `node.cpp` at
`4.7.2-stable`, and these runs are the measurement that agrees with it. The step count with
interpolation on at the real tick fits two steps at best (1.4 px mean), not exactly. A headless run
draws nothing, so the numbers say what the camera's place does, not how a window looks. The `lag` lines
of the suite-pace outputs are not a lag in game time: a tick there is four ticks of travel.

**Probe.** `tests/probes/misty_penguin_camera_places.gd`; its header says what each `CAMPROBE` line is
and the environment it reads. Source revision: the head of the pull request that adds this folder, on
`d865b3f1c` of `main`. `GODOT` is the engine binary (`/Applications/Godot.app/Contents/MacOS/Godot` here);
run from a worktree with the project imported (`tools/check.sh`).

```sh
R="res://tests/tests.tscn -- probes/misty_penguin_camera_places.gd"
# free-frames.txt: frames as the machine draws them, the four combinations, the suite's pace
"$GODOT" --headless --path . $R
# fixed-frame-delta.txt: every frame the same delta
"$GODOT" --headless --path . --fixed-fps 60 $R
# real-time-pace.txt and two-frames-a-tick.txt: the real tick, smoothing on, interpolation off (switched after the tree)
MP_FAST=1 MP_ONLY_SMOOTHED=1 "$GODOT" --headless --path . $R
MP_FAST=1 MP_ONLY_SMOOTHED=1 "$GODOT" --headless --path . --fixed-fps 60 $R
# before-the-tree-free-frames.txt (all four) and before-the-tree-real-tick.txt (smoothing on, interpolation off, real tick)
MP_SET_BEFORE_THE_TREE=1 "$GODOT" --headless --path . $R
MP_SET_BEFORE_THE_TREE=1 MP_FAST=1 MP_ONLY_SMOOTHED=1 "$GODOT" --headless --path . $R
# interpolation-on-real-tick.txt and ...-fixed-delta.txt: smoothing on, interpolation on, the real tick
MP_FAST=1 MP_ONLY_ON_ON=1 "$GODOT" --headless --path . $R
MP_FAST=1 MP_ONLY_ON_ON=1 "$GODOT" --headless --path . --fixed-fps 60 $R
```

Each output is the probe's `CAMPROBE` lines as printed. All eight are kept because the claim is the
contrast between them (interpolation on or off, set before or after the tree, free or fixed frames).
`machine-quiet.txt` is `tools/machine-quiet.py` before each run. The `event` and `trace` lines of the
real-tick outputs have nothing to compare (400 real ticks send nothing in).
