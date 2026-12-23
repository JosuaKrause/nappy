# Lamps on the sides and on the main road

**Step 15 of the plan** (section 1.2). **She sees:** more lamps: one more on one side in four that has no tree and no spot, and on the main road one on each sidewalk of each block, none at its crossings, where up to eight poles stand already.

**The player's words:** the player likes the "street lights" among the new additions (inbox #2445 in plush-yak) and wants to see "everything we planned in game" (inbox #2451 in bouncy-finch).

**What it is:** `fixture_kinds.gd` lays the side lamps in the fourth tile from a rolled end, shifted up to 6 px, 16 px from a tree's pit and 8 px from any foot; they stand where vans stand, so they wait for the rule. Every street but her own, a pedestrian street, an alley and a passage has them.

**Files:** `fixture_kinds.gd`. **Waits for:** steps 7a and 13. **city** and **verify** govern the file. **Checks:** the rules as a test in the game's own cities; `placement_rows.gd` inside 7a's gate; the idle redraws; the pictures of a screen counted against the plan's 3.4. Shown: a stretch of curb with a spot and a parked van.
