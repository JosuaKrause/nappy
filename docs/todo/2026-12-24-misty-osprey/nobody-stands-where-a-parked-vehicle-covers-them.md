# Nobody stands where a parked vehicle covers them

**Seen** (on `main`): on a street running up, a van parked just below somebody who stands there is drawn over them. Of the man with the leaf blower only his cap shows on day 6 of seed 4242, and nothing of him but the leaves on day 5 of seed 7. Anybody who stands above a parked van can be covered this way.

**How often:** not counted. The review saw it at two of the five men it looked at in the running game.

**Replay:** `tools/run.sh --seed 4242 --day 6` (he stands at about (2472, 5376) in the world, the van at (2472, 5440)) and `--seed 7 --day 5`.

**To find out:** how often it happens over many cities and days, to whom, and how far up the screen a parked vehicle's picture covers somebody. The rule that keeps things off his leaves (`GroundAheadRule`) is the neighbor: it asks what stands on the leaves, not what stands between him and the viewer.

**Done when:** nobody who has to be seen stands where a parked vehicle covers them, counted over many cities, and every day keeps what it places or says what it loses.

**Proposed, not asked for:** a rule of the day's placement that keeps a standing person and a parked vehicle apart by the vehicle's picture. The plainer alternative is that the person is drawn over the vehicle there.
