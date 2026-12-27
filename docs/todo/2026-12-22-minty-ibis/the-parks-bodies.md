# The park's people stop her

**What the player gets:** she cannot walk through somebody standing in a park, or a child, and walks round each. What stands there stops her already: the benches, with somebody on them or not, the fountain, the statue, the flower beds and the trash cans.

**The player's words** behind it are the entry plush-badger's (inbox #2669 in fluffy-panda).

**What it is:** the people's part of [plan.md](plan.md), section 3, as its P4, with what stops her in [plan-2.md](plan-2.md), section 2: who stands and a child have a body, and two who talk are one. Lamps and the gravel stop nobody; a tree's trunk stops her (the record striped-kestrel) until the entry gray-finch takes that body out (inbox #2979 in lilac-penguin); the playground's pieces, the swings among them, stop her on the ground their models cover (the record minty-ibis-pebbly-walrus). The hedge is feathery-hawk's.

**A bench and whoever chases her.** A bench, a trash can and a flower bed stop her and no chaser: he runs straight over them. He comes round a fountain and a statue, which are in the map's record of solid ground (`City._record_the_monuments()`). The map keeps the ground solid things stand on tile by tile, a bench is a third of a tile deep, and it is not in that record (`WorldMap.obstruct_body()`). With it there a chaser has to come round, which `EventPursuit` does by a short way once something has held him for half a second. Measured with the charging dog (`tests/probes/minty_ibis_park_walks.gd`, `PROBE_RECORD=1`): a dog already set on her gets round and reaches her behind a bench at 180 places of 200, after about 5.5 s for 2.6 s over the bench; a dog waiting there does not see her over a recorded bench and moves at 3 places of 200, since the record hides her as well as stopping him. So it is switched on only with a bench that does not hide her. On day 12 the people and the police walk round the benches already (`ParkFurniture.way_round_what_stands()`).

**Waits for:** nothing.

**Constraints.** Her way (`ParkLayout.HER_WAY`) stays free past every body, checked before a place is accepted, never thinned out afterwards. From every way in she reaches the calm ground and the swing. Day 12's people who get up and leave take their bodies with them.

**The check:** over generated cities, the ways through every park from every way in; the chases of that probe with a chaser who is stopped by benches, the waiting dog's and the sent one's.
