# The walk out of her door ends where it ended, on every run

**What it gives:** the check `_check_the_game_walks_her_down_and_turns_her` in `tests/test_main.gd`, which holds that the opening walk puts her on the sidewalk straight below her door and turns her the way the route goes, is green on every run or red for a reason.

**What was seen.** Seed 1, her doorstep at (3488, 3762): she reached y 3762 or more, facing the route's way, and 15 physics frames later she stood at y 3760.167, above her doorstep, where the check asks for 3762 to 3772. Red once. It is replayed with `tools/test.sh --shuffle 516437480671` and that shard's list of suites.

**What to find out.**
- Whether somebody of the crowd bumps her once the walk is hers. That is the suspicion and no more. If it is so, nobody of the crowd is at her door in this check.
- Or whether the opening walk gives her back wrong, which would be a fault of the game that the check caught.
- Whether the crowd's part in it is chance by the clock. A check must not depend on how fast the machine is.

**What must not happen:** the check made wider until it passes, before the cause is known.
