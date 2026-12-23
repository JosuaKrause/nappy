# downy-bunny — Blocks are 10 wide and 12 deep, and a house holds a room and a hallway · 2026-12-22

downy-bunny's one item, pull request #2625, on the sizes that are settings (#2539).

**The player's words**, direct quotes: "the actual house wouldn't fit a room and a hallway" and "so the block sizes need to be bigger to fit some reasonable house size" (inbox #2506 in olive-hawk); "I think E is makes sense? 8.5m -- we would apply the 12 tiles uniformly for vertical block size across the city, right?" (inbox #2523 in golden-lemur); of a house as deep as its block, "two floor buildings are okay (the bare roof one)" (inbox #2568 in frosty-elk).

**Built.** The game's own block is 10 tiles wide and 12 deep (`Tuning.BLOCK_TILES_DEEP`), a house at least 4 rows deep (`Tuning.MIN_BUILDING_ROWS`), its roof at least 3 rows, or 2 on a house of 4 rows, which keeps its one floor (`City._most_wall_rows()`). A low building with a body stands on each side of her doorstep. The man who shouts and the mother who chats pace a whole block, 12 tiles up or 10 across. The scene recipes, the recorded walks and the suites stand on the new blocks.

**Measured** (`docs/evidence/downy-bunny-blocks-ten-by-twelve-2026-12-22/`, blocks of 10 by 10 with houses of 2 rows beside these, before the last changes of the branch):
- 40 of 40 cities are made at the first attempt, and none of 200 planned days cuts a calm area off.
- Four houses in five have a roof of 3 rows or more, 5.5 m, on 12 cities.
- The route rig wins 9 of 30 days on both sizes. It neither runs nor dodges, so this does not show that a day is fair.
- A block and its street take 6.33 s up, 5.63 s before, and 5.97 s across. The share up the screen is unchanged; her pace is coral-rabbit's (#2615).
- A dawn takes 0.3 to 0.4 s longer on 4 to 4.5 s, on a busy machine; the review's medians are 0 to 0.6 s longer.

**Defects of the game the new blocks showed, `main` had each.**
- The man who shouts and day 7's second van could be laid beside her line where her view never reaches. `WalkSiting` lays them only in her view. On 24 walks (12 cities, days 6 and 7) nobody waits longer: 3 end without it laid, as before.
- Day 10's neighbor was started by tiles counted as 32 px, while a street's are 36 to 48, so his walk home took 55 to 66 s. The walk drawn is measured now and takes about the 55 s the player confirmed (inbox #1919 in fluffy-sparrow); the review measured 51.5 to 59.0 s, 54.2 to 65.7 before.
- The morning neighbor gave up with a way standing: his search takes 600 tiles for 500 (`StationWay.REPLAN_EXPANSIONS`), the longest way found taking 589. A search that finds nothing takes 13.0 ms at the median, 11.3 before.
- A wall across a dead end beside her block took her building's look and height.
- Along much of the rim of a park of several blocks she counted as standing in the house block across the street, whose middle is nearer. That ground filled the sleep meter twice as fast as the rest of the park, so one walk across the big park filled 99 of 100 of it on `main`, and a park she settled in the edge of was not the one tomorrow spoils. Both ask the lot she stands on now (`CityMap.lot_holding()`).
- The check that one walk across a park does not fill the meter counted a street's tiles as 32 px, and passed on parks that did.

**The calm ground.** The parks grew with the blocks, and one walk across the big one, or up a park of two blocks, would have filled the whole sleep meter (14.89 s of walking for 14.88, 10.96 for 10.52). Calm ground fills 15 times as fast as a street, for 16 (`Tuning.SLEEPINESS_CALM_ZONE_MULTIPLIER`), so a full meter takes 15.9 s in the big park for 14.9, and 7.9 in a small one for 7.4. One walk across fills 94 of 100 in the big park, 97 up a park of two blocks, 90 across one. Whoever settles along a big park's rim, as the route rig does, stays 15 s where it was 7; elsewhere the stay is half a second longer (`measures/tables/m7-calm.md`).

**Saved runs.** `GameSave.FORMAT_VERSION` is 5, for 4. It stands for the blocks of 10 by 12: every seed's city is another one, and a run begun on blocks ten deep is dropped for a fresh title screen, as any save the game cannot read. The game keeps nothing else that could be lost, no file of settings or of best results. 4 was the new streets' (#2511).

**Walked in the running game by the review**, on the branch before the calm rate and `lot_holding()`, beside `main` on the same seeds. It found nothing in play that stands against the change.
- Time left on whole days (16 on each build, walked by the route rig with nothing able to end them): 106 s at the median against 103, at least 62 s against 36.
- The longest stretch with no event in view, walking straight up the sidewalk on day 12: 14.5 s against 7.9.
- The escape (180 s on the clock, four cities, both ways out): 88 to 173 s against 87 to 171. One walk of the eight runs out of time on both builds (seed 555001, the bridge), and the longest one finished has 7 s to spare. The walks are to be timed again with her new pace (#2615).
- The 600-tile search that finds nothing: 12.5 ms at the median and 26 ms at worst, against 9.4 and 11.2 with 500, on a busy machine.

**Found and left.** On some cities one of the escape's two ways has no walk to its exit, 4 of 1,050 on the old blocks and 1 of about 1,300 on these (seed 952; `tests/probes/escape_plain_walks.gd` prints them). The escape is not touched here.

**Picks, open to the player's overturn.**
- A street running up is 20% longer and still has three sections, so it holds 10 to 26% fewer events a metre. It is left so, since a block takes as long up as across once #2615 is in.
- The calm rate of 15 for every park. A park of one block fills twice as fast as the big one by the player's word ("double it for 1x1 calm zones", PLAYTEST-14 11), which a slower rate for the grown parks alone would have broken (2.14 times).
- The shouting man's and the chatting mother's paces of 12 and 10 tiles; the neighbor's 600 tiles.
- Day 9's scene lets its door stand 900 px from the mark (868 before), since two blocks lie between; no rule bounds it, and she walks 1 s longer. Day 10's scene is moved up a block and keeps its limit of 520 px.

**Tried and rejected.** A calm rate for each shape of park (above). Day 10's scene at its old place, its limit raised to 640 and then 560 px: with the true 55 s no start within 880 px of that mark is one the day can draw.
