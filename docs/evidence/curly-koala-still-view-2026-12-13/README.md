# curly-koala: the view holds still on her while she stands at the start of day 3

**Claim.** From day 3 on she is put down below her door (`Stroller.reset_at()`) and, before the fix, the
camera's look-ahead eased south while she stood still, so the whole picture slid. After the fix the view
stays where it started until she steps. **Limits:** one seed and one day, the dev rig's start (it
skips the door shot and takes no input), a 640x360 window, `--invincible`. The numbers are the
vertical shift of the facade of the building above her door (rows 20-120, columns 200-440 of frame 1,
searched in the later frame), so they read a whole-picture slide and say nothing about the first
step, which the unit test (`tests/test_stroller.gd`) holds. The debug readout over the right
edge of the frames is the rig's own and is not part of the change.

**Sources.** Before: `2bd233beafa0a2d46aa89e540587cff25bf3603b` (main, `Stroller.reset_at()` as it was). After:
`c7d4e8404bd79c666477925acb1e373e83157f23` (this branch's code commit; this folder's commit adds only
evidence). The pull request's head is `refs/pull/2162/head`.

**Command** (once per revision, from its checkout, a window on the player's screen):
`RESOLUTION=640x360 tools/shot.sh out.png 6 --seed 4242 --day 3 --no-save --invincible --press snapshot_burst 0.3`.
The burst is about three seconds of frames (`burst.json` has each frame's time; the before run
wrote 36 frames, the after run 35). `python -I measure.py <burst folder>...` (with pillow and numpy)
prints the shifts.

**Scale and timing.** The slide is 32 world px, 64 screen px at 1280x720 (zoom 2) and half of that in the 640x360 window these runs used. The burst's first frame is 0.38 s into the ease (the rig's lead-in), by which time about two thirds of the slide is done, so the 9 px the frames show against frame 1 are the rest of it, not the whole.

**Result** (`measurements.txt`: the first row is the before run, `burst-9163220-001`, the second the after run, `burst-8499644-001`; each pair is the frame number and the vertical shift in px of the facade against frame 1):
before, the picture has slid 6 px by frame 6 and 9 px from frame 12 on; after, 0 px in every frame.

**Kept.** Frames 1, 12, 24 and 35 of each run and both `burst.json`, which is enough to see the slide
(compare the top edge of the building and the door); the other frames and the logs stay in scratch
space. Footprint: 13 files.
