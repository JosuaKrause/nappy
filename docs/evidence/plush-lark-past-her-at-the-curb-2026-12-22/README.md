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

## The counts

How long the crowd's cars stand and what each says it stands for, by `tests/probes/plush_lark_cars_at_crosswalks.gd`: a
`CARS` line a day and place, and a `STAND` line for each stand of 12 s or more that no red light explains.

`stands.txt.gz`, one part a run:
- `days-main-curb`, `days-branch-curb`, `days-main-far`, `days-branch-far`: whole days in six cities
  (`CARS_DAY=<0 to 5> CARS_ONLY=<curb or far> CARS_SECONDS=195`), `main` at 76545e56e31a0db7fe4d7d4fa5f9aa2052a3fd7c against
  this at cf6a0aff28c153baa3ea8d572d60d5a317caf136. `days-main-far` is two of the six, and both are the same to the line.
- `over-main`, `over-branch`, `far3-branch`: three days of 40 s (`CARS_DAYS=3 CARS_SECONDS=40`), her walking back and forth
  over a crosswalk, and far away.
- `trial`: the same three days on the trial the player played, 03ea63649d56ed0ea5a402c60c3a5d61982d5ec5.

`stands-before-pebbly-gecko.txt.gz`: three days of 40 s on `main` before the new streets (`main`, 0ab626667871e902ccce0995b2713a98b25ee61f),
on the new streets (`before-crosswalk-base`, b6b890957e0df5527a8c21b756fe894b95a0faa2) and with this
change's first commit (`after`, 3a8a6ecb5cc524d8c6b24fb875d2963dce39d209).

A car that waits for her before a junction reads as "crossing traffic" in the counts, which is what the probe calls a hold at a
junction.
