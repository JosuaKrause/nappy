# The crowd does not walk where she cannot

**Step C of the plan.** A sidewalk lane whose line lies in a free strip under 28 px is shut to the walkers of the crowd, so that they turn round at a parked van as she must; without it they pass behind a van on a street running across, where the van begins 27 px from the houses and their line is 18 px from them.

**Files:** the crowd's record of standing bodies, `src/crowd/walker_strategy.gd`; the suites of the crowd's bodies and streets. **Waits for:** S and W2. **She sees:** walkers turn round at a parked van.

**Check:** on both fixtures no walker stands in a strip under 28 px beside a body; the crowd's floor and contacts (`tests/crowd_rig.gd`) beside main's. **crowd-traffic** governs the files.
