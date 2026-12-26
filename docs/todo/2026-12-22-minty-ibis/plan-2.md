# The parks with their hedges, fountains and the rest: what changes in the plan

Adds to `plan.md` (its rule, sections 1 to 6, and its pull requests P1 to P5). For the player's "what happened to parks with hedges and fountains and stuff?" (inbox #2672 in round-heron).

**Pictures**, on the branch of the page of pictures (#2231), each linked at the commit that holds it:

| Picture | Shows |
|---|---|
| [parks-1-to-4-together.webp](https://github.com/JosuaKrause/nappy/raw/a07489379612b9511c9cad22c65d58c827fd7c08/docs/evidence/four-parks-hedges-fountain-pond-2026-12-22/parks-1-to-4-together.webp) | the four parks at one scale: 1 a hedge all round, four ways in, a fountain with benches round it, beds; 2 a hedge, two ways in, a pond in one corner, the playground in another, trees in groups; 3 no hedge, a wide lawn, the playground, lamps along the paths; 4 paved, a statue with benches facing it, trees in rows, a low hedge |
| [parks-5-and-6-long-ones.webp](https://github.com/JosuaKrause/nappy/raw/a07489379612b9511c9cad22c65d58c827fd7c08/docs/evidence/four-parks-hedges-fountain-pond-2026-12-22/parks-5-and-6-long-ones.webp) | one block by two, two blocks by one |
| [park-1-as-on-the-screen.webp](https://github.com/JosuaKrause/nappy/raw/a07489379612b9511c9cad22c65d58c827fd7c08/docs/evidence/four-parks-hedges-fountain-pond-2026-12-22/park-1-as-on-the-screen.webp) | her at a way in of the first, and at the fountain |

Put together by script, not captured from a run; the scripts are not in the repository. A park of two by two is 928 by 1008 px: blocks of 10 by 12 tiles with the street between them. The pictures are drawn on blocks of 10 by 10, on which it is 128 px less deep.

## 1. Where each thing stands

One order for every park; a park differs only in what it is given (hedge, ways in, what is in the middle, what its corners are for). New against `plan.md` in bold.

1. **The hedge** on the lot's outer tile, 1.2 m high, or 60 cm round a square. **Its ways in** near the middle of a side, as wide as feathery-hawk's plan lays them (its section 9): two tiles on the north and south, three on the west and east, so 64 and 96 px in a block and 80 to 132 where the gap lies in the street a large park took in. A gatepost stands at each end of the high hedge, and the gravel fills the gap from post to post.
2. The open place, near the middle. **In it a fountain, a statue, a round bed or nothing.** The larger fountain stands in the middle of large parks and the small one elsewhere (a pick, before the player). With the larger one the round is 256 by 176 px, so she walks round it with 49 px between its foot and the grass on the north and south and 68 on the west and east; the small one in the same round leaves 67 and 96.
3. The paths, one from each way in. With two ways in there are two paths, and the far corners are reached over the grass.
4. The playground on a path's edge. **In a large park 7 by 4 tiles**: slide, swings, seesaw, sandbox. In a narrow one 3 by 3 with the swings alone.
5. **A pond**, one use of a corner, beside the open place.
6. The open lawn.
7. Benches: **first round the open place, facing the middle**, then at the sand, **at the pond**, then along the paths.
8. **Beds** 8 px off a path, **a bin** at the end of every second bench, **lamps** 6 px off a path: one inside each way in, one at the open place, one about every 190 px where a park has them all along.
9. Trees: groups in a garden, rows in a square. The new trees are up to three times as wide as today's, so 30 to 40 fill a park where today's count allows 80.
10. People, as in `plan.md`.

## 2. What stops her

| Stops her | Does not |
|---|---|
| the hedge, for everybody on foot, not for sight or noise (feathery-hawk's plan, 1) | lamps (spotted-moose's plan, 1.3) |
| the gatepost, as part of the hedge's last tile (spotted-moose, 1.3) | a tree's crown: she passes under it |
| a tree's trunk at its foot, and no more (inbox #2846 in gentle-sparrow; the entry striped-kestrel) | |
| the fountain's and the statue's footing, today a circle of 26 px, fitted to the new foot: the small fountain's 64 by 41, the larger one's 120 by 77, the statue's 54 by 35 | the sand, the gravel |
| benches, bins, **flower beds**, the slide, the seesaw (spotted-moose, 1.3) | |
| the swings and the sandbox (the record minty-ibis-pebbly-walrus) | |
| who sits or stands (plush-badger) | |
| the pond: new, my pick | |

Flower beds stop her, as spotted-moose's plan gives them a body.

**Measured on the pictures** (one seed each): from the sidewalk she reaches all the ground of every park but one cell of 4 px in park 3. Her middle cannot be on 14% of the ground inside the hedge in park 1, 19% in park 2 (the pond), 6% in park 3, 14% in park 4, 26% in the narrow park, 7% in the wide one. In a hedged park of two by two about 7 of those points are the strip along the hedge. **Not measured:** many seeds, a chase, the dangers in a used park, the frame's time. The sketch does not refuse every gap under 28 px between two bodies; the build does.

## 3. What comes forward, and the order

| | Pull request | Takes in | Waits for |
|---|---|---|---|
| 1 | **The pictures**: bench and sitters (P1), then hedge, gatepost, park lamp, bin, beds, fountain, statue, playground, park trees, with their shadows | dappled-gecko's art; feathery-hawk 6; the pictures 19b, 19d and 19e wait for | nothing |
| 2 | **P2, paths and playground** (`ParkLayout`), written from the start for ways in handed to it, a middle, corners and a larger sand | 19a | #2637, the player's pick |
| 3 | **P3, benches, trees, people**, with beds, bins and lamps | 19b without gateposts, 19c, 19d, 19e | 1, 2 |
| 4 | **P4, bodies** | plush-badger's parks | 3 |
| 6 | **The sizes**: the plan for two by two and the larger city | tiny-finch | the new streets, the player on the long shapes |
| 7 | **The hedge stands**, switched off, with gateposts; what is inside keeps off the ways in | feathery-hawk 3 and 5, the gateposts of 19b | 2, 6 |
| 8 | **Routes end at a way in; her thought at a closed side** | feathery-hawk 4 and 7 | 7 |
| 9 | **Large parks and hedges switched on together** | feathery-hawk 8, tiny-finch | 4, 8 |
| 10 | **P5, quiet squares and woods**, with the low hedge | | 3, 9 |
| 11 | **The pond**, whose pictures are in the game's art | | 9 |

- After 4 the player has parks like 3 in today's sizes; after 9 parks like 1 and 2; after 10 like 4.
- Runs in progress end twice, with 2 and with 9. Holding 2 to 4 back until 9 makes it once, but the player then waits for all of it.
- The old order had 19b to 19e wait for the hedges. They no longer do.

**A thing the build has to settle:**
- **Two ways in on a large park are far apart.** feathery-hawk measured up to 41 tiles round a park of four blocks and gave large parks four ways in for it. When every park is large, somebody has to have two, or that kind is gone. tiny-finch's plan measures it again; ways in on two sides that meet, as drawn, are the shorter walk.

## 4. The models

Everything a park is given is modelled and in the game's art, with its shadow (`ParkThings`, `src/city/park_things.gd`; the record minty-ibis-lilac-dolphin): the pond, the wider round of gravel round a fountain, the gravel at a way in and a larger fountain (4.8 m across) among them. No park of the game draws them yet.

## 5. For the player

1. **Which of the four they want**, and whether a city has all four. Pick: all four; what a park is given is rolled from the city's seed.
2. **The long shapes**, now that they have seen one. Pick: two blocks wide by one deep yes, as an open park. One wide by two deep no: with a hedge the lawn is 8 tiles wide, the path and the playground fill it, and a quarter of it is lost to her.
3. **A pond at all**: nobody asked for it by name but the filer of tiny-finch. Pick: yes, in some parks.
