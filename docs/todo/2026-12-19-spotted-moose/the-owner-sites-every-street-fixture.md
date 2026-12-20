# The owner sites every street fixture and answers every question

**Step 5 of the plan** (sections 2.1, 2.2 and 1.2). **She sees:** nothing; no further thing is laid.

**The player's words:** "we need to be careful about placing them" (inbox #2445 in plush-yak): every place of the streets is decided here, by the rules of section 1.1, before any kind is shown.

**What it is:** the owner sites the spots (two sides in five, the third and fourth tile from a rolled end, with no kind), the lamps of the sides and the main road, the lights for people on foot, and answers every question of 2.1 (the fixtures in a rect, the tiles refused to the day, whether ground may stand, whether a point lies in a `hides` box, the tiles of the walkers' record, how far a figure steps aside, the fixtures of a kind nearest first). Sites come before kinds, so a kind not yet laid leaves its sites empty and laying it later moves nothing. `TrafficLight.place_of()` moves to the model (`TrafficSignals`).

**Files:** `street_fixture_plan.gd`, `fixture_kinds.gd`, `city_fixtures.gd`, `traffic_signals.gd`, `traffic_light.gd`. **Waits for:** steps 2 and 3. **city**, **crowd-traffic**, **designing-classes**, **godot** and **verify** govern the files.

**Checks:** the game's fingerprint equal to step 2's, since nothing more is laid; a census suite with every kind handed in: every rule of 1.1 on the suite's seeds, the same seed the same list, a kind left out moves no other, a mailbox in every field that has a site, no spot on a lesson's side.
