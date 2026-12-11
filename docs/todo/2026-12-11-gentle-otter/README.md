priority: now
upnext: true

# gentle-otter — Mock the city in the seed-pinned suites · filed 2026-12-11

**The player's words** (inbox #2130 in calm-magpie; the playtest file is `docs/playtests/2026-12-11-calm-magpie.md`), direct quote, said about the test audit's churn finding (downy-plover, "A test audit, and the audit as a skill"), that about twelve suites pin a generated city by its seed and re-pick the seed whenever the city generator changes: "how about mocking the city in those cases?"

**Then, about the two seed re-picks that hid real problems** (inbox #2130 in calm-magpie): `test_full_run_c`'s run seed moved off a charging dog that caught her at the doorstep (a defect the game had, fixed by pull request 2125), and `test_posters`' density seeds moved because their floors fell a point short by one seed's noise. Direct quote: "that's why those things should be mocks instead of relying on random seeds"

**Then, about a suite that measures across many generated cities**, such as the poster density check (inbox #2130 in calm-magpie), direct quote: "what is the point of such a test? that's not a test. that's a measurement"

**Read as** (the filer's reading of #2130, not the player's words): the seed-pinned suites test one interaction on a mocked city, made as **writing-tests**' realistic mock in two steps (build the real city once, read off what the case uses, commit only the mock). **This builds on the player's own map rule and replaces none of it** (inbox #1172 in gray-dolphin, the rule behind **writing-tests**' "a hand-drawn map for one specific interaction"): a hand-drawn map is the mocked city, made so that no seed has to be found, and #2130 extends that rule to every seed-pinned case, and takes measurements out of the suite. A realistic walk keeps a real generated map, since the crowd walks off a smaller one. A measurement across generated cities (a density, a share, a spread) is not a test: it leaves the suite and becomes a measurement tool, which still reads generated cities for #1172's reason (a measurement must come from a city that is proven to exist), whose figures go to evidence when the thing it measures changes; the test checks the rule itself on a mocked city, where the expected result is exact. A seed that fails is investigated, since two re-picks hid a real defect and a floor passing by luck, and is never swapped for one that passes. **writing-tests**' line "a hand-drawn map for one specific interaction; a generated map for a realistic walk or a measurement" changes with it, naming #1172.

**The band and the order are the filer's proposal.** Neither note carried a band label and neither is a note from playing, so `now` is proposed, and `upnext: true` because `the-writing-tests-rule-on-maps-and-seeds.md` changes a skill, which goes first (**orchestrating**, "What the orchestrator keeps"). **The order of the items**: `the-writing-tests-rule-on-maps-and-seeds.md` first, since the other two are written against the rule it changes; then `rewrite-the-seed-pinned-suites-on-a-mocked-city.md` and `measurements-leave-the-suite.md`, which share no file and may run together. **What the entry waits on**: `the-writing-tests-rule-on-maps-and-seeds.md` waits on nothing. The other two take the suite list the audit ends with, so each waits on `run-the-audit.md` of downy-plover (a case the audit finds overlapping is removed, not rewritten first), which is the filer's reading and open to the player's overturn.

**Which suites** are the ones the test audit's churn report (its finding that what churns after the programme is mostly seeds and goldens re-picked) and its restatement report (its seed pins) name: each pins a seed or a recorded walk for what the generator happens to lay there. The reports are untracked, so each item names the suites and constants itself.

## What exists today

- **writing-tests** says a specific interaction takes a hand-drawn map "so no seed has to be searched for", a realistic walk and any measurement a generated one (inbox #1172 in gray-dolphin), and that the real city is built only by a direct test of the city or by a suite whose header gives a reason. It also says how a realistic mock is made, in two steps. This entry changes the map line and applies the second.
- **downy-plover's `act-on-the-report.md`** keeps the removals, the merges, the restatements and every other rewrite (`test_route_rig`'s golden walk, the run-log baseline of `test_observers`, `test_acts`' act-count check); the seed-pinned rewrites and the measurements are this entry's.
- **downy-plover's `a-missing-rule-in-writing-tests.md`** is for a rule the audit run finds missing; the seed re-pick rule and the map rule are this entry's `the-writing-tests-rule-on-maps-and-seeds.md`, written once, and that item keeps only what is left (a recording made from the code and re-recorded).

## The twelve suites, each in or out

The churn report names twelve; each is in or out of the rewrite, with the reason:

- **In, item `rewrite-the-seed-pinned-suites-on-a-mocked-city.md`:** `test_seals`, `test_resistance_placement_kinds`, `test_day13_guard`, `test_burnt_door`, `test_checkpoints`, `test_resistance_reach_relocated`, `test_event_manager` (the arterial pair), `test_resistance_replacement` and `test_route_bag` (its `SEED` was re-picked once; the report proposed keeping it, written before the player's words, so the builder reads whether its case is one interaction). `test_park_cordon` and `test_camera_start` come from the restatement report and the churn table.
- **In, item `measurements-leave-the-suite.md`:** `test_posters`.
- **Out:** `test_route_rig`, whose recorded walks are goldens and not a city pick (downy-plover's `act-on-the-report.md`, where the player decides whether the golden comparison goes), and `test_observers`, which boots the whole game and compares a run-log baseline, a composition test beside the full runs ("Proposed, not asked for").

## Proposed, not asked for

The filer's, each open to the player's overturn:

- **That a measurement becomes a probe under `tests/probes/`** (a script run by name that no suite runs, **writing-tests**, "Proposed, not asked for") **or a script under `tools/`**, the builder's choice per measurement, and that the figures go to `docs/evidence/` (**session-captures**) when the placement, the generator or the setting the measurement reads changes. The player said only that it is a measurement.
- **That a sweep asserting an exact guarantee for every generated city, in the generator's own suite** (the street network is connected, every day-1 city has a tutorial route), **stays a test**: it checks a rule exactly, which is not a measurement. The plainer alternative, not chosen: every check over generated cities leaves the suite.
- **That the full runs (`test_full_run_a`, `_b` and `_c`) and `test_observers` keep their generated city**: they test the game's composition over a whole run, which a mocked city cannot play. What the player's words change for them is `the-writing-tests-rule-on-maps-and-seeds.md`: a failing seed is investigated. Open to the player's overturn.
- **That `test_route_rig`'s golden-walk case is not touched here**: the audit lists dropping its golden comparison as the player's call.
