priority: now

# gentle-otter — Mock the city in the seed-pinned suites · filed 2026-12-11

**The player's words** (inbox #2130 in calm-magpie; the playtest file is `docs/playtests/2026-12-11-calm-magpie.md`), direct quote, said about the test audit's churn finding (downy-plover, "A test audit, and the audit as a skill"), that about twelve suites pin a generated city by its seed and re-pick the seed whenever the city generator changes: "how about mocking the city in those cases?"

**Then, about the two seed re-picks that hid real problems** (inbox #2130 in calm-magpie): `test_full_run_c`'s run seed moved off a charging dog that caught her at the doorstep (a defect the game had, fixed by pull request 2125), and `test_posters`' density seeds moved because their floors fell a point short by one seed's noise. Direct quote: "that's why those things should be mocks instead of relying on random seeds"

**Then, about a suite that measures across many generated cities**, such as the poster density check (inbox #2130 in calm-magpie), direct quote: "what is the point of such a test? that's not a test. that's a measurement"

**Read as** (the filer's reading of #2130, not the player's words): the seed-pinned suites test one interaction on a mocked city, made as **writing-tests**' realistic mock in two steps (build the real city once, read off what the case uses, commit only the mock). A measurement across generated cities (a density, a share, a spread) is not a test: it leaves the suite and becomes a measurement tool whose figures go to evidence when the thing it measures changes, and the test checks the rule itself on a mocked city, where the expected result is exact. A seed that fails is investigated, since two re-picks hid a real defect and a floor passing by luck, and is never swapped for one that passes. **writing-tests**' line "a hand-drawn map for one specific interaction; a generated map for a realistic walk or a measurement" changes with it.

**Which suites** are the ones the test audit's churn report (its finding that what churns after the programme is mostly seeds and goldens re-picked) and its restatement report (its seed pins) name: each pins a seed or a recorded walk for what the generator happens to lay there. The reports are untracked, so each item names the suites and constants itself.

## What exists today

- **writing-tests** says a specific interaction takes a hand-drawn map "so no seed has to be searched for", a realistic walk and any measurement a generated one, and that the real city is built only by a direct test of the city or by a suite whose header gives a reason. It also says how a realistic mock is made, in two steps. This entry changes the first and applies the second.
- **The audit's item `act-on-the-report.md`** of downy-plover rewrites tests from the report; this entry's items take over the seed-pinned suites and the measurements from it (its text says so), and downy-plover keeps the removals, merges and restatements.
- **The audit's item `a-missing-rule-in-writing-tests.md`** of downy-plover is for a rule the audit run finds missing; the rule here is the player's, and is this entry's third item.

## Proposed, not asked for

The filer's, each open to the player's overturn:

- **That a measurement becomes a probe under `tests/probes/`** (a script run by name that no suite runs, **writing-tests**, "Proposed, not asked for") **or a script under `tools/`**, the builder's choice per measurement, and that the figures go to `docs/evidence/` (**session-captures**) when the placement, the generator or the setting the measurement reads changes. The player said only that it is a measurement.
- **That a sweep asserting an exact guarantee for every generated city, in the generator's own suite** (the street network is connected, every day-1 city has a tutorial route), **stays a test**: it checks a rule exactly, which is not a measurement. The plainer alternative, not chosen: every check over generated cities leaves the suite.
- **That the full runs (`test_full_run_a`, `_b` and `_c`) keep their generated city**: they test the game's composition over a whole run, which a mocked city cannot play. What the player's words change for them is the third item: a failing seed is investigated. Open to the player's overturn.
- **That `test_route_rig`'s golden-walk case is not touched here**: the audit lists dropping its golden comparison as the player's call.
