priority: now

# gentle-otter — Mock the city in the seed-pinned suites · filed 2026-12-11

**The player's words** (inbox #2130 in calm-magpie; the playtest file is `docs/playtests/2026-12-11-calm-magpie.md`), direct quote, said about the test audit's churn finding (downy-plover, "A test audit, and the audit as a skill"), that about twelve suites pin a generated city by its seed and re-pick the seed whenever the city generator changes: "how about mocking the city in those cases?"

**Then, about the two seed re-picks that hid real problems** (inbox #2130 in calm-magpie): `test_full_run_c`'s run seed moved off a charging dog that caught her at the doorstep (a defect the game had, fixed by pull request 2125), and `test_posters`' density seeds moved because their floors fell a point short by one seed's noise. Direct quote: "that's why those things should be mocks instead of relying on random seeds"

**Then, about a suite that measures across many generated cities**, such as the poster density check (inbox #2130 in calm-magpie), direct quote: "what is the point of such a test? that's not a test. that's a measurement"

**Read as** (the filer's reading of #2130, not the player's words; **writing-tests** now holds the map rule, the measurement rule and the failing-seed rule): the seed-pinned suites test one interaction on a mocked city, made as **writing-tests**' realistic mock in two steps (build the real city once, read off what the case uses, commit only the mock). **This builds on the player's own map rule and replaces none of it** (inbox #1172 in gray-dolphin, the rule behind **writing-tests**' map rule, that one specific interaction takes a hand-drawn map): a hand-drawn map is the mocked city, made so that no seed has to be found, and #2130 extends that rule to every seed-pinned case, and takes measurements out of the suite. A realistic walk keeps a real generated map, since the crowd walks off a smaller one. A measurement across generated cities (a density, a share, a spread) is not a test: it leaves the suite and becomes a measurement tool, which still reads generated cities for #1172's reason (a measurement must come from a city that is proven to exist), whose figures go to evidence when the thing it measures changes; the test checks the rule itself on a mocked city, where the expected result is exact. A seed that fails is investigated, since two re-picks hid a real defect and a floor passing by luck, and is never swapped for one that passes.

**The band and the order are the filer's proposal.** Neither note carried a band label and neither is a note from playing, so `now` is proposed. **The entry waits on nothing**: both items took their suite list from the test audit of downy-plover, whose run is finished (record downy-plover-dotted-bison), and none of the cases they rewrite is among the removals it proposes.

**Which suites** are the ones the test audit's churn report (its finding that what churns after the programme is mostly seeds and goldens re-picked) and its restatement report (its seed pins) name: each pins a seed or a recorded walk for what the generator happens to lay there. The reports are untracked, so each item names the suites and constants itself.

## What exists today

- **writing-tests** says a specific interaction takes a mocked city, made as the realistic mock in two steps, so no seed is searched for; a realistic walk keeps a generated map; a measurement across generated cities is no test; and a failing seed is investigated, never swapped (inbox #1172 in gray-dolphin; inbox #2130 in calm-magpie). The real city is built only by a direct test of the city or by a suite whose header gives a reason. This entry applies the rule to the suites.
- **downy-plover's `act-on-the-report.md`** keeps the removals, the merges, the restatements and every other rewrite (`test_route_rig`'s golden walk, the run-log baseline of `test_observers`, `test_acts`' act-count check); the seed-pinned rewrites and the measurements are this entry's.
- **writing-tests** holds the seed re-pick rule and the map rule (inbox #2130 in calm-magpie), written once, and its "Five kinds that look like restatement" names a pinned seed as a recording of the generator.

## The twelve suites, each in or out

The churn report names twelve; each is in or out of the rewrite, with the reason:

- **In, no item file yet:** the suites a search of `tests/` found pinning a city seed or city number that a generator change last moved, each standing a generated day, a region plan or the day's units and giving its reason in its header: `test_event_manager_units` (`FAR_ROW_CITY_SEED`, the units along a kept way), `test_resistance_crossing` (`CROSSING_CITY_SEED`, day 9's door planned by the dawn), `test_resistance_reach_narrow` (`CITY_WHERE_THE_NEAREST_MAST_IS_FAR`), `test_events_scheduler` (`_CHOICE_CITY_SEED`), `test_route_rules` (`SEED`) and `test_resistance_happenings` (`SEED`). Each is read case by case first: a case that is one interaction is drawn in `DrawnStreetMap`, which lays a home (its notch is ground the day's reach floods from), a swing park or zone and through-alleys, and under which the resistance director places a day's mark; a case that needs the day the generator plans keeps its generated city with its header saying why; a sweep of an exact guarantee stays a test.
- **Out:** `test_route_rig`, whose recorded walks are goldens and not a city pick (downy-plover's `act-on-the-report.md`, where the player decides whether the golden comparison goes), and `test_observers`, which boots the whole game and compares a run-log baseline, a composition test beside the full runs ("Proposed, not asked for").

## Proposed, not asked for

The filer's, each open to the player's overturn:

- **That a measurement becomes a probe under `tests/probes/`** (a script run by name that no suite runs, **writing-tests**, "Proposed, not asked for") **or a script under `tools/`**, the builder's choice per measurement, and that the figures go to `docs/evidence/` (**session-captures**) when the placement, the generator or the setting the measurement reads changes. The player said only that it is a measurement.
- **That a sweep asserting an exact guarantee for every generated city, in the generator's own suite** (the street network is connected, every day-1 city has a tutorial route), **stays a test**: it checks a rule exactly, which is not a measurement. The plainer alternative, not chosen: every check over generated cities leaves the suite.
- **That the full runs (`test_full_run_a`, `_b` and `_c`) and `test_observers` keep their generated city**: they test the game's composition over a whole run, which a mocked city cannot play. What the player's words change for them is **writing-tests**' rule that a failing seed is investigated. Open to the player's overturn.
- **That `test_route_rig`'s golden-walk case is not touched here**: the audit lists dropping its golden comparison as the player's call.
