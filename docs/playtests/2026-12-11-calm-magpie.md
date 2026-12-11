# Playtest calm-magpie — Mock the city in the seed-pinned suites, and no pausing agents for a slow machine

2026-12-11.

Two notes from the orchestrating session, copied from the inbox as they stood when filed. The first (inbox #2130) was said in three parts about the test audit's churn finding (downy-plover); the second (inbox #2131) was said about the machine's load while two agents ran the game.

## #2130

1. **Context** (the assistant's):

   Said about the test audit's churn finding (downy-plover, A test audit, and the audit as a skill): about twelve suites pin a generated city by its seed (test_seals, test_burnt_door, test_posters and others) and re-pick the seed whenever the city generator changes; the report proposed hand-drawn maps, as writing-tests rules.

2. **The note.**

   > how about mocking the city in those cases?

3. **Read as:** (the assistant's interpretation, not the player's words)

   The seed-pinned suites test one interaction against a mocked city rather than a generated one, made as writing-tests' realistic mock in two steps (generate once, keep only the tiles the case uses); a suite that measures across generated cities keeps them and needs a floor that seed noise cannot cross. This shapes the audit's act-on-the-report item.

4. **Context** (the assistant's):

   Said about the audit finding that two seed re-picks hid real problems: test_full_run_c's seed moved off a charging dog that caught her at the doorstep (the defect PR #2125 fixed), and test_posters' density seeds moved because their floors fell a point short by one seed's noise.

5. **The player's words.**

   > that's why those things should be mocks instead of relying on random seeds

6. **Context** (the assistant's):

   Said about the orchestrator's answer that a suite measuring across many generated cities, such as test_posters' density check, keeps its generated cities and needs a floor one seed's noise cannot cross. writing-tests now says "a hand-drawn map for one specific interaction; a generated map for a realistic walk or a measurement".

7. **The player's words.**

   > what is the point of such a test? that's not a test. that's a measurement

8. **Read as:** (the assistant's interpretation, not the player's words)

   A measurement across generated cities (a density, a share, a spread) is not a test and leaves the suite: it becomes a measurement tool whose figures go to evidence when the thing it measures changes (balance), and the test checks the rule itself on a mocked city, where the expected result is exact. writing-tests' line allowing a generated map for a measurement changes with it.

## #2131

1. **The note.**

   > everything feels sluggish right now

2. **Context** (the assistant's):

   The orchestrator found swap almost full (6.5 of 7 GB) and a load of 12 to 16 with two agents running the game, and paused the city test-audit agent to free the machine; the player answered the second line.

3. **The player's words.**

   > you don't need to pause things

4. **Read as:** (the assistant's interpretation, not the player's words)

   A sluggish machine is no reason to pause running agents; the engine limit (two game-running agents at once) is what bounds the load, and the orchestrator keeps the work moving.
