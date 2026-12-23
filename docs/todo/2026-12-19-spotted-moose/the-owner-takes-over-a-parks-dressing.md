# The owner takes over a park's dressing

**This step and 19b to 19e are built by the entry minty-ibis** (a park is laid out, not strewn), all but
19b's gateposts, without waiting for the hedges; what it builds is not built a second time from here.

**Step 19a of the plan** (sections 1.3 and 2.1). **She sees:** nothing; every prop of every park stays where main has it.

**The player's words:** "we need to be careful about placing them" (inbox #2445 in plush-yak); the parks are placed by the same owner as the streets.

**What it is:** a new `ParkFixturePlan`, one calm area, takes over `City._dress_block()`'s work; the parks' fixtures are laid from the block's starting purpose and are fixed for the run, as a quiet square's footing is, so a park's change of purpose moves no walkable tile.

**Files:** new `park_fixture_plan.gd`; `city_fixtures.gd`, `city.gd`. **Waits for:** step 8 of the entry feathery-hawk (the hedged parks' hedges, ways in and paths). **city**, **designing-classes** and **godot** govern the files. **Checks:** every prop of every park where main has it, on every day of a park's arc.
