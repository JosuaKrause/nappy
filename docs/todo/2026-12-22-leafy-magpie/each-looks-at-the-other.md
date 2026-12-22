# Each looks at the other

**What the player gets:** no car of the crowd drives through a person of the crowd.

**Proposed, not asked for** (the assistant's, open to the player's overturn): the cure needs both sides. A car waits for somebody who is on its lane or about to step onto it, and a walker waits at the curb for a gap. The car alone cannot do it, since a walker steps in front of one that cannot stop, and the walker alone cannot, since a car does not look. The plainer alternative is to leave it as it is, since the crowd's people are scenery.

**What may not change:** the cars that stood without end at crosswalks (inbox #2566 in fluffy-koala) do not come back. With walkers always crossing, a car that waits for each of them never goes, so a car gets its turn.

**Files:** `src/crowd/car_strategy.gd`, `src/crowd/walker_strategy.gd`, `src/crowd/crowd.gd` and the suites of the crowd's junctions; **crowd-traffic** governs them.

**Built when:** the probe of [README.md](README.md), run on the same three cities with her standing at the curb, finds no walker's middle inside a driving car's strike box, and the stands that pull request #2597 takes away have not come back, by its own counts.
