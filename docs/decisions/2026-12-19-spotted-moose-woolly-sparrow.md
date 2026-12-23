# spotted-moose — The owner sites every street fixture and answers for it · 2026-12-22

Step 5 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, sections 1.1, 1.2, 2.1 and 2.2), from the player's "we need to be careful about placing them" (inbox #2445 in plush-yak). She sees nothing: the game lays the kinds it laid before.

## What was built

- **`StreetSpots`** (model) sites the spots and gives each its things; **`StreetFixturePlan`** (model) sites the lights for people on foot, the main road's lamps and the sides' lamps beside the crossings' lamps; **`StreetSide`** (data) is one sidewalk of one street in px, which both place on.
- **`FixtureKinds`** has a row a kind and `laid()`, the kinds the game lays. A suite or a probe hands its own to `CityMap.lay_fixtures()`.
- **`CityFixtures`** answers the rest of 2.1: `standing_in()`, `may_stand()`, `hides()`, `tiles_walked_round()`, `step_aside()`. Nothing in the game asks these five yet; they are on kept lines of `tools/test_only_members.txt` until their steps do.
- **`TrafficSignals.heads()`** says where the main road's lights stand; the city draws from it and the plan sites from it, in place of `TrafficLight.place_of()`.

## Measured

- **The game places what main places**: `placement_fingerprint.gd`, 18823 lines, none different. `tile_grid_dawns.gd`, 42 dawns and their crowds, none different.
- **Time**, two runs each on a loaded machine: 42 dawns 120.3 and 106.3 s on main, 102.3 and 108.3 s here; making six maps 3.4 and 3.5 s, and 3.3 and 3.6 s. No difference beyond the spread. Laying every kind takes about 63 ms once a run, against about 21 for the game's own.
- **How many a city**, 18 cities, blocks of 10 by 10 and then 10 by 12 (`docs/evidence/spotted-moose-every-site-2026-12-22/counts.txt`):

| | Plan | 10 by 10, mean (least to most) | 10 by 12 |
|---|---|---|---|
| spots | about 200 | 157 (139 to 172) | 161 (137 to 177) |
| hydrants | 50 | 40 (30 to 51) | 41 (32 to 51) |
| mailboxes | 25 | 25 | 25 |
| relay mailboxes | 12 | 12 | 12 |
| newspaper boxes | 20 | 9 (6 to 12) | 9 (7 to 14) |
| bins | about 100 | 78 (67 to 94) | 80 (65 to 96) |
| lamps on sides and the main road | 92 | 85 (76 to 94) | 86 (77 to 94) |

## Where the plan's numbers do not come out

- **About 157 spots and not 200.** The plan counted 506 ordinary sides; these cities have 454 to 466, and the sides with a tree, on her street, on a lesson's street or with both ends at an opening have none. The share, two sides in five, is the plan's and is kept.
- **Newspaper boxes cannot reach 20.** A city has 31 to 39 sides before shops or a civic block, so about a dozen spots. Drawn by the plan's weight there were none to two a city; every such spot that no mailbox takes now has them.
- **On blocks 12 tiles up every rule holds**, and the number of things stays the same, since it goes by the side and not by its length: 0.99 spots to 1000 px of side against 1.06. A spot leaves 8 tiles of such a side in one piece, not 6, and its lamp, in the fourth tile, stands further from the far end.

## Choices the plan leaves open

- **From one mailbox a field to 25.** The plan gives one to each field of 4 by 4 blocks, which is 9 in a city of 11 by 11, and 25 in all. The other 16 go to the lowest values left, each a block or more from every other mailbox. Without the block's distance, two stood face to face across one street on the drawn map.
- **"Two blocks"** from a mailbox to a relay mailbox is the way along one street and then the other, middle of spot to middle of spot.
- **The end of a side** is rolled among the ends that pass the rules, as a crossing's lamp rolls its corner, and not rolled first and dropped.
- **Neither side of a lesson's street has a spot**, the plan's own fallback, since which side a lesson takes is not a fact of the map.
- **Which way a thing faces**: a lamp and a hydrant the road, the mailboxes and newspaper boxes the houses.
- **A light for people on foot** stands at the corner between the walk's end and the other road, 6 px behind both, where a crossing's lamp stands elsewhere: its reach of 16 and 12 px is the plan's.
- **A bin's fixed roll for its state** (order 10 of 2.2) is left to the step that reads it; its seed is its own, so adding it moves nothing.

## Open for later steps

**A side lamp may stand on a lesson's street**, none to five a city: the plan bars spots there and not lamps. A lamp refuses the day its own tile, so step 15 checks that every lesson still stands.

**Relay mailboxes bunch where the mailboxes leave room**: on the drawn city ten of the twelve stand in its lower left, two of them face to face across one street. The plan keeps them from a mailbox and names no distance between two of them, so none is added here; it is settled before step 11 lays them.
