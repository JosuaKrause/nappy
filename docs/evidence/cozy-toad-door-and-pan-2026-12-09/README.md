# cozy-toad: the door opens, she steps out, the door closes; the pan ends on her (2026-12-09)

**The claim.** Day 1's opening shot ends on the frame her own camera starts from, to the pixel, and
her view holds still once she is shown; her street door stands open while the view holds on it with
her not yet shown, she appears on the doorstep with the door open, and the door shuts behind her a
moment later. Before this change the hand-back frame itself already matched, and what moved was her
camera's look-ahead easing in from nothing after she appeared, against the way the shot had come.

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
- `before-headless-frames.txt`: the booted test's frame series on unchanged game code: the shot's last
  frame and her first are the same point, then the view slides left 4.6, 4.1, 3.7 ... world px a tick.
- `test-main-before-after.txt`: the booted test's own lines, with `Stroller.settle_the_view()` taken out
  (the slide fails it at 41 px within its window) and as committed (0 px at the hand-back, none after).
- `measure_burst_shift.py`, `make_sheets.py`: the two scripts that made the text and the pictures.

## Source and commands

- Before: game code at `bb32aa747` (the branch's base; only `tests/test_main.gd` differed). After:
  `0a801db7f`, this branch's first commit, with a clean tree. The after revision is on this pull
  request's branch: from a fresh clone, `git fetch origin refs/pull/<this PR>/head`, then check out
  `0a801db7f`.
- The bursts came from the run folders `rig-222935-seed4242-v0.30.0-rc.11-227-gbb32aa747-dirty`
  (before) and `rig-224626-seed4242-v0.30.0-rc.11-228-g0a801db7f` (after), each under `asked/burst-*`;
  only the frames the sheets show are kept, drawn into the sheets.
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
