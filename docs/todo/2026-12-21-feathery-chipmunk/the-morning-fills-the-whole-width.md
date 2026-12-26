# The morning fills the whole width

**What happens:** in a precinct, a street paved for people, walkers may use every tile across. When a day starts all of them are on the two sidewalks' lanes and the middle is empty. It fills only as walkers come back into the crowd at its edge.

**Why:** when the day's crowd is put down, a walker's lane is drawn before his place, so nobody knows yet that the place is a precinct.

**What it should do:** the lane is drawn for the street he is put on, so the middle has its share from the first minute.

**Files:** `src/crowd/crowd.gd`, `src/crowd/walker_strategy.gd`, and the suites of the crowd's streets; **crowd-traffic** governs them. **Better after** pull request #2549, which changes how a walker is put down. **Check:** the share of walkers on each lane of a precinct in a day's first second against the same after some minutes; on a day with no precinct every walker stands where he does today.
