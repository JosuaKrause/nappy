# A measurement across generated cities is a tool, not a test

**Asked** (inbox #2130 in calm-magpie): a check that measures across many generated cities is a measurement and not a test.

The first is `tests/test_posters.gd`: its density floors over `SEEDS` were re-picked because they fell a point short by one seed's noise, a floor that two seeds' noise can cross. It is split in two. The measurement, how many posters a generated city gets, becomes a tool that prints the figures over as many cities as it needs, and the figures go to `docs/evidence/` when the placement, the generator or the setting that sets the density changes (**session-captures** says where, **balance** when the number is a balance number). The test is the rule the measurement stood in for (where a poster may stand, how many a block of a given kind takes), checked on a mocked city with an exact expectation.

The builder then reads the other suites for the same shape: a check whose expectation is a measured share, density or spread with a margin over several seeds, and files each as one of these. The reports do not list them, since they read churn and restatement and not what a check measures. A check over generated cities that asserts a rule exactly for every city is not a measurement and stays (the entry's README, "Proposed, not asked for").

A tool is a probe or a script under `tools/` and follows **cli-tools** when it is the latter; either says in its header which change to the code it reads makes its figures stale.
