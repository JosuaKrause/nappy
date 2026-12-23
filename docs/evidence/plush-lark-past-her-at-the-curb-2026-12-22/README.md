# Cars at a crosswalk she stands at

`past-her-at-the-curb.webp`: 18 seconds of the game, half size, 8 pictures a second. She stands at the curb of a
crosswalk with her stroller off the road. For five seconds a car waits for her; then it goes past her; the next one
waits, she crosses, and it drives on.

`a-step-out-in-front-of-a-car.webp`: 6 seconds of the game, half size, 12 pictures a second. In the traffic's turn she runs out from the
curb with a car 45 px short of her that drives at 104 px/s. It stands 7 ticks of 30 a second later, its nose over the edge of the
crosswalk, and she goes on over. Made as the other, with `CLIP_STEPS=1 CLIP_AT=2 CLIP_SETTLE=23`, on 21d4909a312b3e456e78838be972b61a6db3c745.

**How the first was made.** `CLIP_AT=2 CLIP_SETTLE=20` and `tests/probes/plush_lark_curb_clip.gd` (its header has the whole
command), seed 4242, day 2, the third nearest crosswalk to her door, 1280x720 at 30 frames a second, on the game of
commit fe19b96aa4b6e823adb2468b17fe2b5e26ab4aa9. The traffic is the day's own, and another run of the same command can meet
other cars. She is put at the curb and walked over by the probe.

**What it does not show.** `--invincible` is on, which stands the day's clock still too: in a played day the baby's
crying would end it before she has stood there so long. One step off the curb is one step:
what any other meets is `steps-and-walkers.txt`'s and `tests/test_crosswalk_step_out.gd`'s to say.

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
  `days-branch-curb` asked again at 21d4909a312b3e456e78838be972b61a6db3c745, which waits at the crosswalk a car turns onto, has the same 42 stands,
  one of them 0.1 s shorter.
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
- `past-a-junction` (`STEP_OVER=1 STEP_CASES=60 STEP_SEED=21`) and `onto-the-main-road` (`STEP_LIGHTS=1 STEP_CASES=100 STEP_SEED=21`, the cars
  that turn out of the street across): the same probe at 21d4909a312b3e456e78838be972b61a6db3c745, a car that goes straight over a junction or turns in it, a line a way and a light.
  `onto-the-main-road-on-main` (`STEP_CASES=150`): its strikes on `main` at 6527fcf1c76b, where the rig cannot ask for touches.
- `two-greens`: `tests/probes/plush_lark_turns_at_a_light.gd`, how many of 7 cars that all turn onto the main road get through in each of two
  greens of a side street, by what she does at that crosswalk. The first line's 6 is of a rig just built and not repeated by any other.
- `walkers-main`, `walkers-branch` and `walkers-head`: `tests/probes/plush_lark_walkers_on_the_paint.gd`, a minute a day with her at
  the curb, how often the crowd's cars drive through its walkers on a crosswalk. `main`'s game before the pass; the pass before the
  one-question rule, which 21d4909a312b3e456e78838be972b61a6db3c745 repeats to the last number; and the game as it is, at
  bac742ace25d9bbacbccd51f0dfd7113e5b44392 (under `refs/pull/2597/head`).

## The table

`table.txt`, one part a run, all at 39b2a9e04 against `main` at 30afb539f. The films and `steps-and-walkers.txt` are of the passes named beside them.
- `table-main-seed-1` and `-2`, `table-branch-seed-1` and `-2`: `tests/probes/plush_lark_table.gd` with `TABLE_CASES=16` and `TABLE_SEED=1` or `2`,
  a line a kind of junction, and each strike of the branch's.
- `more-cases-of-five-cells`: the five cells in which 16 cases had one strike more than `main`'s, with `TABLE_CASES=200 TABLE_SEED=7`.
- `corner-main` and `corner-branch`: `tests/probes/plush_lark_off_the_main_road.gd`, seeds 3 and 4, 600 cases each.
- `stands-before-a-car`: `tests/probes/plush_lark_stands_before_a_car.gd`.
- `walks-main` and `walks-branch`: `tests/probes/golden_pelican_pull_off_walks.gd`, a line a walk without its lists.

- `tick-cost`, `tick-cost-full-junction-branch` and `-main`: `tests/probes/plush_lark_tick_cost.gd`, `head` being the branch. The days are
  in ms at the least time the fixed piece of work (`a yard`) took in any run; the full junctions as they ran, with other work on the machine.

`stands.txt.gz` has the whole days of the same commit as `days-one-question-curb`.
