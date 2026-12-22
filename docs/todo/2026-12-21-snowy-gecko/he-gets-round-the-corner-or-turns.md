# He gets round the corner, or turns

**What happens:** in a precinct (a street paved for people) a walker of the crowd who meets a body four or five tiles wide with only three rows left to get round it can stop at its corner and stand there for good: 8 of 2,065 walks of a sweep that put a body one to five tiles wide at every place in a precinct's last seven rows. With two bodies staggered across the paving it is far more often, 178 of 525 walks on the player's street up the screen (the [review](https://github.com/JosuaKrause/nappy/pull/2549#pullrequestreview-6453455518) of pull request #2549).

**Why:** the check that keeps him out of a body refuses both halves of his step, the one ahead and the one to the side.

**What it should do:** he steps to the side alone when that is free, or turns round, as a walker does where there is no way on.

**Files:** `src/crowd/walker_strategy.gd`, `lane_mover.gd`, and the suites of the crowd's streets; **crowd-traffic** governs them. **Better after** pull request #2549, which changes the same file. **Check:** the same sweep, with nobody standing at its end.
