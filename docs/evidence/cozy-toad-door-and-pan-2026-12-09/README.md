# cozy-toad: the door opens, she steps out, the door closes; the pan ends on her (2026-12-09)

**The claim.** Day 1's opening shot ends on the frame her own camera starts from, to the pixel, and
her view holds still once she is shown; her street door stands open while the view holds on it with
her not yet shown, she appears on the doorstep with the door open, and the door shuts behind her a
moment later. A skipped shot cuts to the same view with the door open and her ground already laid,
and the door shuts behind her the same way. Before this change what moved was her camera's
look-ahead easing in from nothing after she appeared, against the way the shot had come; the windowed
before burst shows no step at the hand-back itself, the first step after the shot stops being that
slide.

**Limits.** One seed (4242), one window size (1280x720), one desktop run per side, no touch and no
portrait phone. A burst is twelve frames a second, so it cannot show a single drawn frame, only that
nothing moves between its frames. A burst's offsets are measured by aligning a central crop of each
frame with the frame before (`measure_burst_shift.py`), in screen pixels (the camera's zoom is 2, so
a world pixel is two screen pixels); walkers moving through the crop raise the residual but do not
move the best alignment. The headless numbers are the viewport's own canvas transform, read once a
frame by the test.

## What each file is

- `doors-closed-open-sealed-4x.png`: the three pictures of her street door at four times their size,
  rendered by `tools/svg-preview.sh` (the game's own SVG parser): A the ordinary `art/props/door.svg`,
  B the new `art/buildings/home_door_open.svg`, C the sealed `art/buildings/home_door_sealed.svg`.
- `before-burst-frames-12-23.png`, `before-burst-shift.txt`: the windowed burst of the shot's end on
  unchanged game code. Frames 2 to 13 are the shot travelling (up to 68 screen px a frame); it stops
  at frame 14 and the view then swings back the other way, +19, +15, +12, +9, +6 ... screen px a
  frame, about 85 screen px over 1.3 s: her look-ahead easing in toward the way she faces.
- `after-burst-frames-13-28.png`, `after-burst-door-frames-13-28.png`, `after-burst-shift.txt`: the
  same burst on this branch. The camera arrives at frame 14 and every later frame moves 0 px: the
  door's open beat (frames 14 to 19, she not yet shown), her stepping out with the door open (frame
  20) and the door shut behind her (frame 28). The door strip is a full-size crop of her door and
  doorstep from each frame.
- `skip-burst-frames-4-19.png`, `skip-burst-door-frames-4-19.png`, `skip-burst-frame-7.png`,
  `skip-burst-shift.txt`: a windowed burst of a skipped shot on this branch (rev `1fc575a28`). The
  machine was loaded, so this burst holds 23 frames about 0.13 s apart rather than 36. Frames 2 to 6
  are the shot travelling; the skip lands between frames 6 and 7, and frame 7 (kept at full size) is
  her view, whole, with the door open and the whole HUD up, the pause button included; every later
  frame moves 0 px, and the door has shut by frame 10.
- `skip-pause-late-burst-frames-4-19.png`: the same skip at rev `2d5f46438`, before the pause button
  was shown with the HUD: frame 7 has the HUD up without the pause button, which joins it on frame 8.
- `skip-unfixed-burst-door-frames-4-19.png`, `skip-unfixed-burst-shift.txt`: the same skip one commit
  earlier (rev `d7279e0f5`), before the hand-back prepared her scenery: frame 7 has the right part
  of her view black, her door's right half included, and frame 8 is whole. This is the failed trial
  that `2d5f46438` fixes.
- `before-headless-frames.txt`: a probe's frame series on unchanged game code (rev `bb32aa747`): the
  view slides left 4.6, 4.1, 3.7 ... world px a tick after she is shown. The probe paired each centre
  with the camera current one frame earlier, so its frame labelled the shot's last already holds her
  camera's centre: it is no evidence about the hand-back frame itself, only about the slide after it.
- `test-runs-review.txt`: the booted and unit suites as committed, and with each mutation that the
  review asked to see fail: the shot's line ended on where her camera stands (a 46 px move at the
  hand-back, which fails both suites), `Stroller.settle_the_view()` taken out (0 px at the hand-back,
  then a 41 px slide, which fails), and a skip without her scenery prepared (12 chunks of her view
  unprepared, which fails), and a skip whose pause button waits for its own step (the HUD up, the
  button not, which fails).
- `measure_burst_shift.py`, `make_sheets.py`: the two scripts that made the text and the pictures
  (`make_sheets.py --skip <burst dir> <out dir>` makes the two skip sheets).

## Source and commands

- Before: game code at `bb32aa747` (the branch's base; only `tests/test_main.gd` differed). After:
  `0a801db7f`, this branch's first commit, with a clean tree. The after revision is on this pull
  request's branch: from a fresh clone, `git fetch origin refs/pull/2090/head`, then check out
  `0a801db7f`.
- The bursts came from the run folders `rig-222935-seed4242-v0.30.0-rc.11-227-gbb32aa747-dirty`
  (before) and `rig-224626-seed4242-v0.30.0-rc.11-228-g0a801db7f` (after), each under `asked/burst-*`;
  only the frames the sheets show are kept, drawn into the sheets. The skip bursts came from
  `rig-003448-seed4242-v0.30.0-rc.11-234-gd7279e0f5` (unfixed, clean) and
  `rig-003705-seed4242-v0.30.0-rc.11-235-g2d5f46438-dirty` (ground fixed, pause button late; dirty
  only in this folder's `make_sheets.py`, no game code) and
  `rig-010754-seed4242-v0.30.0-rc.11-237-g1fc575a28` (both fixed, clean), each under `asked/burst-*`.
- The skip bursts: `tools/shot.sh <scratch>/skip.png 9 --seed 4242 --title --press ui_accept 1
  --press key:space 4.5 --press snapshot_burst 4 --player-view` (the shot skipped by a space press
  at 4.5 s, mid-way back; the burst runs from 4 s to 7 s).
- Both bursts: `tools/shot.sh <scratch>/<side>.png 10 --seed 4242 --title --press ui_accept 1
  --press snapshot_burst 6 --player-view` (the title held up and started by the accept action at 1 s,
  so the shot plays; the burst runs from 6 s to 9 s).
- Measurement: `python3 -I measure_burst_shift.py <burst dir>`; pictures: `python3 -I make_sheets.py
  <door renders dir> <before burst dir> <after burst dir> <new scratch dir>`, both needing numpy and
  Pillow, which the project's own environment does not carry (run here with a local Python holding
  both).
- Door renders: `tools/svg-preview.sh --out <scratch> --scale 1 --scale 4 --grid
  art/buildings/home_door_open.svg art/props/door.svg art/buildings/home_door_sealed.svg`.

Left out: the bursts' other frames, the runs' logs and the still each `shot.sh` run writes at its end.
