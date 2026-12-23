# Park lamps, gateposts and bins

**The entry minty-ibis builds this step** (a park is laid out, not strewn), all but the gateposts, which go with the hedge, and it is not built a second time from here.

**Step 19b of the plan** (section 1.3). **She sees:** in a hedged park, a gatepost each side of a way in, lamps on the lawn (2 or 3 in a small park, 4 or 5 in a large one) and a park bin beside a bench's end. Gateposts and lamps have no body; the bin has one.

**The player's words:** "we need to be careful about placing them" (inbox #2445 in plush-yak); "I want to see everything we planned in game" (inbox #2451 in bouncy-finch).

**Files:** `park_fixture_plan.gd`, `fixture_kinds.gd`. **Waits for:** nothing. The pictures of the lamp, dark and lit with its glass, and of the gatepost are in the game's art (`ParkThings`, `src/city/park_things.gd`), on the page `park`, which the game holds from its start; the post's shadow is part of the hedge end's. The bin is the streets' (`art/illustrated/street-fixtures/bin_*`). The gateposts are laid here: the plan of the entry feathery-hawk opens the ways in and their hedges, and this step stands the two posts of each way in. A park's bodies keep 40 px from each other, from the hedge and from the swing; nothing stands on a path, in a way in or on the cell behind it. **city**, **cues**, **designing-classes** and **godot** govern the files.

**Checks:** the strip of 28 px in every park; calm areas as on main; day 12's swing reached; the walkable tiles the same at every stage of a park's arc (`tests/test_blocks.gd`); the frame's time in a park, read as step 11's. **Shown:** a park's path with bench, lamp, bin and bed, once this and the later park steps have laid them; this step's own still shows the gateposts, lamps and bin.
