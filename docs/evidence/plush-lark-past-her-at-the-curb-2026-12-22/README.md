# Cars at a crosswalk she stands at

`past-her-at-the-curb.webp`: 18 seconds of the game, half size, 8 pictures a second. She stands at the curb of a
crosswalk with her stroller off the road. For five seconds a car waits for her; then two cars go past her, slowly; the
next one waits again, she crosses, and it drives on.

**How it was made.** `CLIP_AT=2 CLIP_SETTLE=20` and `tests/probes/plush_lark_curb_clip.gd` (its header has the whole
command), seed 4242, day 2, the third nearest crosswalk to her door, 1280x720 at 30 frames a second, on the game of
commit 5a916c5654f3f3099b9dd3e2eec611e499c01e67. The traffic is the day's own. She is put at the curb and walked over by
the probe.

**What it does not show.** `--invincible` is on, which stands the day's clock still too: in a played day the baby's
crying would end it before she has stood there so long. That no step off the curb is into a car that strikes her is
`tests/test_crosswalk_step_out.gd`'s to say.
