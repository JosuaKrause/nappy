# The rule keeps the day's ground off a fixture

**Step 7a of the plan** (section 2.3). **She sees:** nothing; it is what lets bodies stand without a van drawn inside one.

**The player's words:** "we need to be careful about placing them" (inbox #2445 in plush-yak).

**What it is:** `FixtureGroundRule`, a `StreetRule` in `StreetInvalidation` (which judges every candidate plan and every later placement), asks the owner with the ground the row stands on (the pieces of `BodyStance.of_plan(map, plan)`) and holds 8 px from every foot, no cross-section of a body, and nothing that stands still in a `hides` box. A kind the game does not lay yet stays unlaid; the day keeps off the fixture and the fixture never gives way.

**Files:** `src/events/model/street_rules/fixture_ground_rule.gd`, which refuses a standing body whose ground reaches a lamp's foot and passes over the crowds (`EventDef.stands_in_ranks()`): this step gives it the 8 px, every kind and the two crowds; `street_invalidation.gd`. **Waits for:** nothing. **city**, **events**, **designing-classes** and **godot** govern the files.

**Checks:** with every kind handed in, `tests/probes/placement_rows.gd` on the same six cities and four days (start values: 2215 or more of 2241, each day within 2% of main's 580, 634, 487 and 540, each row printed beside main); no ground of the day within 8 px of a foot and no body in a body's cross-section, as a test, the protest's and the firefight's included, which on days 12 to 14 reach over a lamp (`REACHES_A_LAMP` in `tests/test_events_placement.gd` leaves the two out, and goes here); on days 1 and 2 every lesson main places stands, on the suite's seeds and on 18 cities; the game's own fingerprint equal to main's but for the lamps.
