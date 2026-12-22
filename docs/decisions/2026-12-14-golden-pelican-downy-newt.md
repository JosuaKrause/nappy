# golden-pelican — The streets and blocks take the player's sizes · 2026-12-21

Step G of golden-pelican's signed plan, pull request #2511: the switch to the streets the player chose. A street running up the screen has sidewalks of 80 px and a road of 128, one running across has 72 and 96, a block is 10 tiles of 320 px, and the city is 194 by 182 tiles (6976 by 6400 px, where it was 5120 by 5120). The vehicles and the ground's pictures are the old ones until their own steps.

## What was built

- **The sizes** (`Tuning`): `ROAD_TILES_UP` 3, `BLOCK_SIZE` 10, the four widths, the calm multiplier 16 (from 21). A pacing beat is a block long and asks the lattice. The horn (2.9 s on a road running up, 2.2 s on one running across), its watch and the amber (2.4 s) follow from the widths.
- **Save format 4**; an old save is dropped, as the player accepted (inbox #2496 in mossy-lark).
- **What spans a road is fitted to it**: the checkpoint's boom is stretched along its arm, the crash's two cars cover both lanes, a crosswalk's stripes begin where its road begins, and a seal reaches as far as its own street and not the widest one.
- **A building laid over a street is drawn to its lot's edges.** Such a lot (an apartment complex, the power station, a cul-de-sac's wall) is no whole number of 32 px cells. The front counted cells by rounding and the city by tiles, so complexes and the station stood with black holes in them. The last column and row are drawn back to the lot's edge, and the tiles under a cell are found by place. The station's yard has gravel to its block's edges.
- Building and roof shadows read the map's grid. The 26 scene recipes are converted.

## Measured, main beside the new streets

The probes, under `tests/probes/`: the walks `m184_route_timing.gd`, the events placed `placement_rows.gd`, those on screen `merry_lark_four_measures.gd`, the noise `m117_decay.gd`, the cars `golden_pelican_lane_traffic.gd`. Every comparison is by rate, since one seed makes two different cities.

| | main | new |
|---|---|---|
| A whole walk with the baby and home, mean of 9 runs | 73 s | 87 s |
| Events placed a day (18 cities, days 1 to 14) | | 10 to 30% more |
| the same, on screen at once, mean on day 1 | 0.99 | 0.70 |
| The man who shouts, the leaf blower, over 14 days a city | 117, 112 | 247, 243 |
| Cars standing still, share of car frames (20 cities, day 1) | 0.24 | 0.33 |
| Noise on the main road's sidewalk, day 1, points a second | 6.0 | 3.1 |

- **More events at the same number of places drawn**: the wider streets leave more ground on which her way stays open, so the rules refuse less. No number of the declared table was changed (curly-marmot's plan, section 4). They are farther apart, so fewer are around her at a time.
- The crash's field costs the same on every width of street, so its intensity stays 50.

## Decided on the way

- **The courtyards' second archway and the least rows of four are not in this step**, although the signed plan put them here "once". Each changes every city too and is looked at by itself: the first is the entry minty-bunny's item, the second a step of sandy-penguin's plan, both before the next release. (The orchestrator's pick, open to the player's overturn.)
- **The blocks go in at 320 px and are to grow.** Shown her home on blocks of 320, 256 and 208, the player said "all four cases of her home less deep look silly. the actual house wouldn't fit a room and a hallway" and "so the block sizes need to be bigger to fit some reasonable house size" (inbox #2506). Nothing built here depends on the block's size but the pinned seeds, the recipes and the measurements, so the switch went in first and the bigger block is a step of its own, in one go with the least rows of a house. (The orchestrator's pick, open to the player's overturn.)
- **The neighbor of the mornings may turn back** where a roadblock drawn after his way was laid shuts the only street: no way is guaranteed him (inbox #1919 in fluffy-sparrow). His suite asks that he goes in, or that no way was left.

## Known, and left to its step

- **The cyclist and the schoolchildren are easier to avoid**: his inner radius of 33 px was chosen to reach the far lane of her own sidewalk (PLAYTEST-25 7), which is now 36 or 40 px away. The pack of schoolchildren reaches her full only in the lane it runs in, and the far lane, 32 px off before, now lies in the weaker part of its noise. The noise step T3 of sandy-penguin's plan sets both.
- Small cars on wide roads until step H, and the crash's drawn cars inside bodies larger than they are until step K.
- Two of the same event may stand on one block (`EVENT_SPACING_SAME`, 256 px).
- Day 2's loud crash stands in its street's mouth in 27 of 30 cities (29 on main).
- Over a street two wall sheets can share a tile, and a building's shadow can sit a few px off its roof line.

## Tried and rejected

- **A louder crash** (intensity 70) to pass the suite's price check: the price is the same on every width, and the check's walk had started farther out on a wider street. The walk starts where the crash is heard.
- **The recorded walk of day 12 at 40 samples**: after 31 the walker has reached the calm ground and paces to settle the baby, and that pacing's phase differs between machines.
