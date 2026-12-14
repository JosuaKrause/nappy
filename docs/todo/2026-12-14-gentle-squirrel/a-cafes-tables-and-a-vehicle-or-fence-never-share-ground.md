# A café's tables and a moving van, a delivery van or a works fence never stand on the same ground

**What the player gets:** no street where a café's tables stand inside a moving van, a delivery van or a works fence.

**The measurement:** 11 collisions in 40 runs of the day plan; seed 901, day 7, about 28.7 s in, `--route mark,task,calm,home`, reproduces one. A builder starts by reproducing that case, then counts the same over more seeds and days to know the rate and which pairs collide (only the three named are known).

**What has to be decided at the build:** where the placement rule for the pairs lives (the **events** skill says how an event's ground is checked before it is accepted), which of the two gives way, and that a refusal costs no fairness contract of the row that gives way. The **events** and **city** skills are read first.

**What is judged:** the same seeds and days, run again, show no overlap, and a street with a café and a van beside one another still looks like a street.
