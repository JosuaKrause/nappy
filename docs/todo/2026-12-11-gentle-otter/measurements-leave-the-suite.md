# A measurement across generated cities is a tool, not a test

**Asked** (inbox #2130 in calm-magpie), direct quote: "what is the point of such a test? that's not a test. that's a measurement" Nothing waits on the test audit any more: its run is finished (record downy-plover-dotted-bison) and `test_posters` is not among the removals it proposes. **Read as**: a check that measures across many generated cities is a tool and not a test.

Each suite below has a check whose expectation is a measured share, density or spread with a margin, read over generated cities, sampled days or rolls. Each is split in two. The measurement becomes a tool that prints the figures over as many cities as it needs (a probe under `tests/probes/`, whose header says which change to the code it reads makes its figures stale, as `tests/probes/merry_elk_poster_density.gd`'s does), and the figures go to `docs/evidence/` when the placement, the generator or the setting that sets the measured number changes (**session-captures** says where, **balance** when the number is a balance number). The test is the rule the measurement stood in for, checked on a mocked city or a hand-built input with an exact expectation. A check over generated cities that asserts a rule exactly for every city is not a measurement and stays (the entry's README, "Proposed, not asked for").

**Open, each read from the suite's own lines:**

- `tests/test_blocks.gd`: the share of ordinary streets that are tree-lined is at most a cap on every seed, with a "some seed has trees" guard.
- `tests/test_generator.gd`: a city averages at least `MIN_CUL_DE_SACS` dead ends and at least `MIN_BIG_BUILDINGS` big buildings over the seeds (two floors on means; the all-seed guarantees in the same suite stay).
- `tests/test_crowd_coverage.gd`: the main road's walker count against the busiest other corridor's, a ratio under 1.25 on the uniform day and above 1.25 times that on an ordinary day, on one city.

The suites other pending items own (the seed-pinned ones in `rewrite-the-seed-pinned-suites-on-a-mocked-city.md`, the resistance suites) and the removal candidates of downy-plover's audit are not listed here.

The tool reads generated cities, for #1172's reason: a measurement must come from a city that is proven to exist (inbox #1172 in gray-dolphin). A tool is a probe or a script under `tools/` and follows **cli-tools** when it is the latter; either says in its header which change to the code it reads makes its figures stale.
