# Each looks at the other

**What the player gets:** no car of the crowd drives through a person of the crowd.

**The player's words:** "the movement logic and crossing wait logic and pedestrian logic needs updating. has nothing to do with the graphics" (inbox #2752 in calm-gecko).

**The rule shown to them in clips, of which they said "cool"** (inbox #2752 in calm-gecko); the mechanism is the assistant's: a walker looks before stepping onto any road and waits at the curb; a car waits for who is on its lane; without a light whoever is on foot goes first, where a car can brake calmly; and a car that has stood for 4 seconds gets its turn, with the people at the curb letting it go.

**What may not change:** the cars that stood without end at crosswalks (inbox #2566 in fluffy-koala) do not come back. With walkers always crossing, a car that waits for each of them never goes, so a car gets its turn.

**Files:** `src/crowd/car_strategy.gd`, `src/crowd/walker_strategy.gd`, `src/crowd/crowd.gd` and the suites of the crowd's junctions; **crowd-traffic** governs them.

**Built when:** the probe of [README.md](README.md), run on the same three cities with her standing at the curb, finds no walker's middle inside a driving car's strike box, and the stands that pull request #2597 takes away have not come back, by its own counts.
