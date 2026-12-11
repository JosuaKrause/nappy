# writing-tests: a measurement is not a test, and a seed is never re-picked to pass

**Asked** (inbox #2130 in calm-magpie): the rule changes with the mocks.

**writing-tests** says, in its opening list, "A hand-drawn map for one specific interaction; a generated map for a realistic walk or a measurement", and in "A suite tests the one module it is named for" says which map a test uses depends on what it checks, with a measurement on a real generated map. Both change:

- **A measurement is not a test.** A check that measures across generated cities (a density, a share, a spread) is a tool whose figures go to evidence when what it measures changes, and the rule it stood in for is tested on a mocked city with an exact expectation. The map a test uses is a mock built in two steps; a generated map stays for a realistic walk, where the whole street network is what the test needs.
- **A seed is never re-picked to pass.** A test whose seed fails after a change is investigated: the failure is the game's, the rig's or the test's, and in two cases the seed moved off a real defect and a floor passing by luck. The rule is stated where the skill says a test passing only on the seed it was written against holds nothing.

The skill's account of the player's words cites them as `inbox #2130 in calm-magpie` and quotes none. The change goes in a pull request of its own, reported as a skill change (the skill, what was missing, the moment it showed, what the text now says), and `test-audit`'s second question needs no change: it asks what a test can fail on.
