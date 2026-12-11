# writing-tests: a measurement is not a test, and a seed is never re-picked to pass

**First of the entry, and waits on nothing.** **Asked** (inbox #2130 in calm-magpie), direct quotes: "that's why those things should be mocks instead of relying on random seeds" and "what is the point of such a test? that's not a test. that's a measurement"

**Read as** (the filer's reading, not the player's words): the rule changes with the mocks. **writing-tests** says, in its opening list, "A hand-drawn map for one specific interaction; a generated map for a realistic walk or a measurement", and in "A suite tests the one module it is named for" that which map a test uses depends on what it checks. Both are the player's rule (inbox #1172 in gray-dolphin), which this item builds on and does not replace: it names #1172, says a hand-drawn map is the mocked city made so that no seed has to be found, and extends it to every seed-pinned case.

- **A measurement is not a test.** A check that measures across generated cities (a density, a share, a spread) is a tool, reading generated cities for #1172's reason, whose figures go to evidence when what it measures changes; the rule it stood in for is tested on a mocked city with an exact expectation. A generated map stays for a realistic walk, where the whole street network is what the test needs.
- **A seed is never re-picked to pass.** A test whose seed fails after a change is investigated: the failure is the game's, the rig's or the test's, since two re-picks hid a real defect and a floor passing by luck. It is stated where the skill says a test passing only on the seed it was written against holds nothing.

**Against downy-plover's `a-missing-rule-in-writing-tests.md`**: this item writes the seed re-pick rule and the map rule once; that item keeps only what is left, a recording made from the code and re-recorded (the run-log baseline, a recorded walk).

The skill's account of the player's words cites them as `inbox #2130 in calm-magpie` and quotes none. The change goes in a pull request of its own, reported as a skill change (the skill, what was missing, the moment it showed, what the text now says), and `test-audit`'s second question needs no change: it asks what a test can fail on.
