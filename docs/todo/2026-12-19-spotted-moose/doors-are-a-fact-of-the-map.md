# Doors are a fact of the map

**Step 16 of the plan** (sections 1.4 and 2.3). **She sees:** nothing.

**The player's words:** trees are kept rare because they hide events (PLAYTEST-58); this is what lets a larger tree keep off a door.

**What it is:** a house's door is not on the map today: `Building._build_entrance()` rolls its bay in the drawn house, so the owner, a pure function of the map, cannot keep a crown off it. This step makes the doors a fact of the map (`FrontDoors`), read by both.

**Files:** new `front_doors.gd`; `building.gd`. **Waits for:** the widening (step G of the entry curly-marmot) and the step of sandy-penguin that makes a bay two tiles (N). **city** and **designing-classes** govern the files. **Checks:** the plan's table gives none for this step; the plan's rules imply two, which the builder starts from: no draw of the city generator moves (2.2), so the bay `FrontDoors` returns is the bay the drawn house shows and the game's fingerprint equals main's; and nothing but a light redraws while she stands still (3.4). The builder states the rest in the pull request.
