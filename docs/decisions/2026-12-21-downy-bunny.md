# downy-bunny — Blocks are 10 wide and 12 deep, and a house holds a room and a hallway · 2026-12-22

downy-bunny's one item, pull request #2625, on the sizes that are settings (#2539).

**The player's words**, direct quotes: "the actual house wouldn't fit a room and a hallway" and "so the block sizes need to be bigger to fit some reasonable house size" (inbox #2506 in olive-hawk); "I think E is makes sense? 8.5m -- we would apply the 12 tiles uniformly for vertical block size across the city, right?" (inbox #2523 in golden-lemur); of a house as deep as its block, "two floor buildings are okay (the bare roof one)" (inbox #2568 in frosty-elk).

**Built.** The game's own block is 10 tiles wide and 12 deep (`Tuning.BLOCK_TILES_DEEP`), a house at least 4 rows deep (`Tuning.MIN_BUILDING_ROWS`), its roof at least 3 rows, or 2 on a house of 4 rows, which keeps its one floor (`City._most_wall_rows()`). A low building with a body stands on each side of her doorstep. The man who shouts and the mother who chats pace a whole block, 12 tiles up or 10 across. The scene recipes, the recorded walks and the suites stand on the new blocks.

**Measured** (`docs/evidence/downy-bunny-blocks-ten-by-twelve-2026-12-22/`, blocks of 10 by 10 with houses of 2 rows beside these, before the last changes of the branch):
- 40 of 40 cities are made at the first attempt, and none of 200 planned days cuts a calm area off.
- Four houses in five have a roof of 3 rows or more, 5.5 m, on 12 cities.
- The route rig wins 9 of 30 days on both sizes. It neither runs nor dodges, so this does not show that a day is fair.
- A block and its street take 6.33 s up, 5.63 s before, and 5.97 s across. The share up the screen is unchanged; her pace is coral-rabbit's (#2615).
- A dawn takes 0.3 to 0.4 s longer on 4 to 4.5 s, on a busy machine.

**Defects of the game the new blocks showed, `main` had each.**
- The man who shouts and day 7's second van could be laid beside her line where her view never reaches. `WalkSiting` lays them only in her view. On 24 walks (12 cities, days 6 and 7) nobody waits longer: 3 end without it laid, as before.
- Day 10's neighbor was started by tiles counted as 32 px, while a street's are 36 to 48, so his walk home took 55 to 66 s. The walk drawn is measured now and takes the 55 s the player confirmed (inbox #1919 in fluffy-sparrow).
- The morning neighbor gave up with a way standing: his search takes 600 tiles for 500 (`StationWay.REPLAN_EXPANSIONS`), the longest way found taking 589. A search that finds nothing takes 13.0 ms at the median, 11.3 before.
- A wall across a dead end beside her block took her building's look and height.

**Found and left.** On some cities one of the escape's two ways has no walk to its exit, 4 of 1,050 on the old blocks and 1 of about 1,300 on these (seed 952; `tests/probes/escape_plain_walks.gd` prints them). The escape is not touched here.

**Picks, open to the player's overturn.**
- A street running up is 20% longer and still has three sections, so it holds 10 to 26% fewer events a metre. It is left so, since a block takes as long up as across once #2615 is in.
- The shouting man's and the chatting mother's paces of 12 and 10 tiles; the neighbor's 600 tiles.
- Day 9's scene lets its door stand 900 px from the mark (868 before), since two blocks lie between; no rule bounds it, and she walks 1 s longer. Day 10's scene is moved up a block and keeps its limit of 520 px.

**Tried and rejected.** Day 10's scene at its old place, its limit raised to 640 and then 560 px: with the true 55 s no start within 880 px of that mark is one the day can draw.
