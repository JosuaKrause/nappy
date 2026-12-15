# The arrow over somebody sent at her is out of view after their first step

**What the player gets:** a cyclist sent down her line comes into the picture from its edge, the arrow over their head too, and nothing of them appears inside it.

**What is known** (measured by the reviewer of pull request #2380). `EventFootprints.footprint_of()` widens every row's box by 6.5 px, which covers a first step, and merges the danger caret's rectangle in after that. With the first step asked of every row, the check in `tests/test_no_pop_in.gd` fails for the cyclist alone, and 2.75 px more around the caret clears it for every row.

**What to do.** The caret's rectangle gets the room the rest of the box has, by the same rule and not by a number of its own, and the check asks the first step of every row. What that changes in where and when each comes into view is given as the record quiet-puffin-azure-ibis gives it for the robber.

**What stays:** how long a warning stands before its danger arrives, and how fast each is.
