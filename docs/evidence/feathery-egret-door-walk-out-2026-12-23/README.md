# The start of a day at her door · 2026-12-23

Run seed 2, the game's own window at 1280 by 720, recorded with `tests/probes/day_start_frames.tscn` at a fixed
step (so the freeze is not in the clips), 50 ms a picture, the game's own pace.

- `before-and-now-the-empty-doorway.webp`: day 1 from the title's press, from 1.3 s before the picture comes to
  rest until she has walked for two seconds of her own. Left commit 6f12e9db4377d46fa378e4315d93255f8a1fe5b1 (main
  before the change), right commit d6b008ab3 of this change's branch. The first 0.7 s of the two seconds asked for
  and the picture's west part are left out, since a stall and a van still drawn in the old way stand there.
- `day-three-door-shuts-as-she-walks-off.webp`: day 3 at the same commit, with `DAY_START_STAND=1.2`: she comes
  out, stands before her open door, walks down off it and it shuts. It is cut round the door wherever the camera
  goes, so that the road, where the cars are still the old ones, stays out, and it ends before the door leaves the
  screen.
- `frame-times.png`: how long every drawn frame took, in real time, one start of each, the right side at commit
  103b2c08e4595fe9b6dcc0b1a007aef9091e04df. Read against each other and not as the times of another machine: the
  runs shared a busy one.
