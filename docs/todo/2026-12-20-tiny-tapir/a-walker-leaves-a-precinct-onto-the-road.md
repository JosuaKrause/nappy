# A walker leaves a precinct onto the road

**What happens:** a walker who leaves a precinct (a street shut to cars, paved over) on one of its middle lanes keeps that lane past the precinct's end, out on the road, for blocks. On today's streets in a minute's crowd on a hand-drawn map with a precinct on a street running across: 1005 frames of it.

**What it should do:** at the precinct's end a walker on a middle lane steps to a sidewalk lane, or turns, as one does at a body. **Not looked into yet:** whether the lane is picked when it enters the precinct, or kept because nothing asks again at its end.

**Files:** `src/crowd/walker_strategy.gd`, `lane_mover.gd`; the suites of the crowd's streets. **Waits for:** curly-marmot's step C, which writes `walker_strategy.gd`. **Check:** the minute's crowd of `tests/test_crowd_on_the_players_streets.gd` without the exception it states for this (`_keeps_a_precincts_lane()`), on both widths. **crowd-traffic** governs the files.
