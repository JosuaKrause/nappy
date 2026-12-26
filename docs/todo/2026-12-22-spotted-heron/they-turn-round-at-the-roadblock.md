# They turn round at the roadblock

**What happens:** in city 4242, on day 9, walkers of the crowd are held on one spot at the roadblock, (3200, 3136), for as long as was watched, 80 seconds. At the end four of them stood inside each other.

**Not looked into yet:** why they do not turn round, as a walker does where there is no way on.

**What it should do:** a walker who cannot go on past a roadblock turns back after a moment, and no two stand in one place.

**Files:** the crowd's walkers (`src/crowd/walker_strategy.gd`, `lane_mover.gd`) and their suites; **crowd-traffic** governs them. **Check:** the same place and day, watched for the same 80 seconds, and day 9's roadblock on other cities.
