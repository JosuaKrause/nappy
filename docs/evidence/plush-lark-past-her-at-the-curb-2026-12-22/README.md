# Cars at a crosswalk she stands at

`past-her-at-the-curb.webp`: 18 seconds of the game, half size, 8 pictures a second. She stands at the curb of a
crosswalk with her stroller off the road. For five seconds a car waits for her; then it goes past her; the next one
waits, she crosses, and it drives on.

**How it was made.** `CLIP_AT=2 CLIP_SETTLE=20` and `tests/probes/plush_lark_curb_clip.gd` (its header has the whole
command), seed 4242, day 2, the third nearest crosswalk to her door, 1280x720 at 30 frames a second, on the game of
commit fe19b96aa4b6e823adb2468b17fe2b5e26ab4aa9. The traffic is the day's own, and another run of the same command can meet
other cars. She is put at the curb and walked over by the probe.

**What it does not show.** `--invincible` is on, which stands the day's clock still too: in a played day the baby's
crying would end it before she has stood there so long. It shows no step off the curb in front of a car that drives:
that is `steps-and-walkers.txt`'s and `tests/test_crosswalk_step_out.gd`'s to say.

**The film the player answered** (inbox #2601 in misty-hare) is of the first pass, at
ef011ebc09a6f33076abc3bdfdc9fb4f5a13dc3d. In the same scene a car went by her at 110 to 125 px/s there and at about 105 on the
pass as it is, and sped up once its middle was past her instead of its tail.

## The counts

How long the crowd's cars stand and what each says it stands for, by `tests/probes/plush_lark_cars_at_crosswalks.gd`: a
`CARS` line a day and place, and a `STAND` line for each stand of 12 s or more that no red light explains.

`stands.txt.gz`, one part a run:
- `days-main-curb`, `days-branch-curb`, `days-main-far`, `days-branch-far`: whole days in six cities
  (`CARS_DAY=<0 to 5> CARS_ONLY=<curb or far> CARS_SECONDS=195`), `main` at 76545e56e31a0db7fe4d7d4fa5f9aa2052a3fd7c against
  this at 78a192cd99187c2b6d9fc4f3ed11ddb8357d84da, far away at cf6a0aff28c153baa3ea8d572d60d5a317caf136, whose pass is the first one
  (`days-branch-curb-first-pass`) and no concern of a car far from her. `days-main-far` is two of the six, and both are the same to the line.
- `over-main`, `over-branch`, `far3-branch`: three days of 40 s (`CARS_DAYS=3 CARS_SECONDS=40`), her walking back and forth
  over a crosswalk, and far away; `over-branch` at 78a192cd99187c2b6d9fc4f3ed11ddb8357d84da, `over-branch-first-pass` and `far3-branch` before it.
- `trial`: the same three days on the trial the player played, 03ea63649d56ed0ea5a402c60c3a5d61982d5ec5.

`stands-before-pebbly-gecko.txt.gz`: three days of 40 s on `main` before the new streets (`main`, 0ab626667871e902ccce0995b2713a98b25ee61f),
on the new streets (`before-crosswalk-base`, b6b890957e0df5527a8c21b756fe894b95a0faa2) and with this
change's first commit (`after`, 3a8a6ecb5cc524d8c6b24fb875d2963dce39d209).

A car that waits for her before a junction reads as "crossing traffic" in the counts, which is what the probe calls a hold at a
junction.

`steps-and-walkers.txt`, one part a run:
- `drawn` (`STEP_CASES=250 STEP_SEED=11`), `grid` (`STEP_GRID=1`): `tests/probes/plush_lark_step_out.gd` at
  fe19b96aa4b6e823adb2468b17fe2b5e26ab4aa9, how often she was struck or touched by a car that moved, a line a way.
  `lanes-5-px-further` (`STEP_CASES=80 STEP_SEED=5`): the same at 78a192cd99187c2b6d9fc4f3ed11ddb8357d84da, with the road lanes' lines moved 5 px toward the middle of
  the road by hand, which is in no commit.
- `walkers-main` and `walkers-branch`: `tests/probes/plush_lark_walkers_on_the_paint.gd`, a minute a day with her at the curb, how
  often the crowd's cars drive through its walkers on a crosswalk, `main`'s game before the pass against this one's.
