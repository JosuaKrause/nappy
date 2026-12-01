# The drawn camera's place across two runs — evidence for misty-penguin's first item

**Claim.** In two unchanged headless runs of day 8 (run seed 777, the repeatable-day suite's
fixture) the camera's `get_screen_center_position()` at the top of a tick agrees across runs only
when its smoothing and its physics interpolation are both off, or when every frame has the same
delta (`--fixed-fps 60`). With smoothing on and interpolation off it still differs on more than half
the ticks of the retained run, by up to half a pixel at the suite's pace and up to 1.7 px at the real
tick with frames drawn as they come; no event or director decision parted in any of the six such pairs
measured (two in the retained output, four in two earlier runs of the same probe). With interpolation
on, all four pairs of the retained run parted at the loose dog's sending-in (ticks 156 to 159). With
one frame drawn a tick the smoothing is stepped three times a tick, and with frames drawn as they come
four times (the `model` lines), so the smoothed place follows the frame loop and not the tick.

**Limits.** One city seed (4242), one run seed (777), one day (8), 400 ticks, three walks per
combination compared with the first, on a busy machine (`machine-quiet.txt`: CPU load 0.38 to 0.63
a core on 8 cores for every run, above the 0.25 the tool calls quiet; no run was waited for). The
default pace is the suite's: one tick a frame at `Engine.time_scale` 4, so a tick's delta is 4/60 s
and her tick travel is four times the game's; `MP_FAST=1` runs the real tick (1/60 s). The engine's
source is not in the repository, so the number of smoothing steps is a fit to the measured places,
not a quoted line of code, and what makes the engine take them is not pinned. A headless run draws
nothing, so the numbers say what the camera's place does, not how a window looks.

**Probe.** `tests/probes/misty_penguin_camera_places.gd`; its header says what each `CAMPROBE` line
is. Source revision: the head of the pull request that adds this folder (the probe is part of it),
on `d865b3f1c` of `main`.

**Commands**, from a worktree with the project imported (`tools/check.sh`); `GODOT` is the engine
binary (`/Applications/Godot.app/Contents/MacOS/Godot` here):

```sh
# free-frames.txt: frames as the machine draws them, the four combinations, the suite's pace
tools/test.sh probes/misty_penguin_camera_places.gd
# fixed-frame-delta.txt: every frame has the same delta
"$GODOT" --headless --path . --fixed-fps 60 res://tests/tests.tscn -- probes/misty_penguin_camera_places.gd
# real-time-pace.txt: the real tick, frames as they come, smoothing on and interpolation off only
MP_FAST=1 MP_ONLY_SMOOTHED=1 tools/test.sh probes/misty_penguin_camera_places.gd
# lockstep-one-frame-a-tick.txt: the real tick, one frame each, smoothing on and interpolation off only
MP_FAST=1 MP_ONLY_SMOOTHED=1 "$GODOT" --headless --path . --fixed-fps 60 res://tests/tests.tscn -- probes/misty_penguin_camera_places.gd
```

Each output is the probe's `CAMPROBE` lines as printed; the runner's other output is left out.

**Retained, and why.** All four outputs, because the claim is the contrast between them: the free
frames show the parting, the fixed delta shows it vanishes, and the other two show the smoothing's
steps and the size of its lag at the real tick. `machine-quiet.txt` is `tools/machine-quiet.py`
before each run. In the two `MP_FAST=1` outputs the `event` and `trace` lines have nothing to
compare (a real-time walk of 400 ticks sends nothing in), and the `model` and `lag` lines are the
point. The `lag` lines of the two suite-pace outputs are not a lag: a tick there is four ticks of
game time.
