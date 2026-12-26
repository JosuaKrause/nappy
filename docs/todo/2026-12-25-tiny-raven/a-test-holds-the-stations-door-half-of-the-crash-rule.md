# A test holds the station's door half of the crash rule

**What there is:** whoever looks on at a crash leaves her width free before an alley's mouth and before the power station's door (`_has_somebody_in_a_way_in()` in `src/routes/seal_planner.gd`). The case in `tests/test_seals.gd` that holds it draws an alley only, so nothing holds the door's half (the review of #2797).

**Built when:** a suite goes red with the door's half taken out.
