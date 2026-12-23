# The park's people stop her

**What the player gets:** she cannot walk through somebody standing in a park, or a child, and walks round each. A bench stops her already, with somebody on it or not.

**The player's words** behind it are the entry plush-badger's (inbox #2669 in fluffy-panda).

**What it is:** [plan.md](plan.md), section 3, as its P4, with what stops her in [plan-2.md](plan-2.md), section 2: a bench has the foot it is drawn with, two who talk are one body, and the fountain's and the statue's footing is fitted to their new feet. Trees, lamps, the swing, the sand and the gravel stop nobody. The hedge is feathery-hawk's.

**A bench and whoever chases her.** A bench stops her and no chaser: he runs straight over it. The map keeps the ground solid things stand on tile by tile, a bench is a third of a tile deep, and it is not in that record (`WorldMap.obstruct_body()`). With it there a chaser has to come round, which `EventPursuit` does by a short way once something has held him for half a second. Whether he does so at a bench is measured before it is switched on: running straight and sliding, as before that rule, he reached her behind a bench at 2 places of 200 (`tests/probes/minty_ibis_park_walks.gd`). On day 12 the people and the police walk round the benches already (`ParkFurniture.way_round_the_benches()`).

**Waits for:** nothing.

**Constraints.** 28 px stay free past every body, checked before a place is accepted, never thinned out afterwards. From every way in she reaches the calm ground and the swing. Day 12's people who get up and leave take their bodies with them.

**The check:** over generated cities, the ways through every park from every way in; the chase of that probe with a chaser who is stopped by benches.
