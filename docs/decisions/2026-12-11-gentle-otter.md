# gentle-otter — The writing-tests rule on maps and seeds · 2026-12-11

## What the skill says

**writing-tests** ("Which map a test uses depends on what it checks") holds four rules, from the player's notes on the seed-pinned suites (inbox #2130 in calm-magpie), built on the map rule (inbox #1172 in gray-dolphin) and replacing none of it:

- A test of one specific interaction uses a mocked city: the hand-drawn map made as the realistic mock in two steps, so no seed is searched for and a change to the generator cannot move the case. This reaches every case that would pin a generated city by its seed.
- A test of a realistic walk keeps a generated map, since the crowd's lanes run on the whole street network and walk off a smaller hand map.
- A measurement across generated cities (a density, a share, a spread) is not a test: it has no expected result to fail on, only a floor one seed's noise can cross. It leaves the suite and becomes a measurement tool that still reads generated cities, and the rule it stood in for is tested on a mocked city with an exact expectation.
- A failing seed is investigated and never swapped for one that passes. Two re-picks hid a charging dog that caught her at the doorstep (fixed by the pull request that closed snowy-yak) and density floors that passed by luck.

## Reasons and what was left

- The line "a hand-drawn map for one specific interaction; a generated map for a realistic walk or a measurement" is replaced: its measurement half contradicted the player's note that a measurement is not a test.
- A sweep that asserts an exact guarantee of every generated city stays a test in the generator's own suite; the plainer alternative, that every check over generated cities leaves the suite, was not chosen. It is listed in the skill's "Proposed, not asked for", with the probe-or-tool place for measurements and the full runs keeping their generated city.
- **test-audit** and **verify** needed no change: the audit's second question asks what a test can fail on, and **verify**'s "measurement" is a measurement of the game, a different thing.
- The suites themselves are rewritten by the entry gentle-otter's other two items, which wait on the audit's report.
