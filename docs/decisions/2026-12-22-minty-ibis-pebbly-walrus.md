# minty-ibis-pebbly-walrus — The playground stands in the parks · 2026-12-23


The playground's part of the entry's item on what a park is given, with what was left of step 19d of spotted-moose and the playground of curly-walrus's step 2.

**The player's words**, direct quotes: "the playground is still a super primitive drawing"; "okay on the playground parts. the sand background needs some update. if we have a proper sandpit now then the playground floor itself should be crashpad flooring mats or whatever is used for playground floors" (inbox #2736 in amber-marten). Of pictures of the floors and of the layout (inbox #2752): "no mats looks good. the light mat can go in front of the slide but not under the swing. the rubber tiles look good. for the poured rubber remove the light ellipse. don't use today's sand"; "the sandbox is too small to have kids playing in them"; "show me a proper layout not just the individual piees"; and of that layout "looks good".

**Built.**
- **A soft floor and no sand**: gray rubber tiles, or poured rubber in one color, inside a band of concrete; one light mat at the slide's end and none under the swings. A park has one or the other by lot, half and half (`GroundTiles.play_floor_of()`).
- **8 by 6 tiles with swings, slide, seesaw and sandbox where the park is two blocks wide, 3 by 3 with the swings alone elsewhere** (`ParkLayout.LARGE`, `SMALL`; `Playground` says where each piece stands). In forty cities all 19 parks two blocks wide have the large one with all their paths, and the 121 others the small one.
- **It lies 18 px off its path**, and a short length of the path's gravel leads to where its floor is open from side to side, with a lamp beside it, as in the picture the player saw.
- **The sandbox is 80 by 64 px and drawn in two**, sorted by its far and its near edge, so that two or three children kneel between its planks. In a small park two children stand beside the swings; nobody digs in rubber.
- **The pieces are among a park's solid things** (`ParkFurniture`), stood before everything else, so every bench, can, bed and whatever a day puts there keeps her way past them. Each stops her on the ground its model covers (`ParkThings.FEET`). Whoever chases her comes round the slide as round a fountain, and runs over the rest and between the legs of the swings.
- **Day 12's task is touched round the modelled swings**: an ellipse of 41 by 29.5 px round the middle of the ground they cover, which she reaches from any side she is stopped on.
- **The save's format is 7.** The tiles of a playground are part of a seed's city, so a run in progress is dropped once.

**Measured** beside the parks' middles without it (709aba2c1).

| Forty parks on day 2 / 5 / 8 / 11 (`tests/probes/minty_ibis_playground_day.gd`) | before | with it |
|---|---|---|
| ground of the park free for her | 89.8 / 89.8 / 90.0 / 89.2 % | 85.7 / 85.7 / 85.8 / 84.8 % |
| how fast sleepiness fills there | 23.56 / 23.56 / 23.57 / 25.45 | 23.45 / 23.45 / 23.45 / 25.36 |
| how fast excitement falls there | 2.0 on every day | the same |
| solid things in them | 247 / 247 / 244 / 224 | 305 / 305 / 303 / 273 |
| things of the day in the whole city | 1525 / 1735 / 2207 / 2060 | 1525 / 1735 / 2207 / 2059 |
| of them in parks | 179 / 179 / 209 / 198 | the same |

- Two hundred parks of each size: as many benches in the small ones as before (three), eight or nine for six to nine in one of four blocks; on blocks ten tiles deep, which only a run's own setting makes, a few parks have two; 4.9 trees for 5.6 in a park of one block and as many as before in the larger ones.
- Her walks from side to side of every park of three cities, days 3 and 11, by the game's own `Stroller`: 180 of 180 arrive and she never stands. From every free place on and round both playgrounds she walks in all eight directions with the pram before her and nothing holds her (`tests/test_playground_lanes.gd`).

**Tried and left.**
- **The floor right against the path**, as the sand was: there is no room for a lamp there and no way in to see.
- **7 by 4 tiles**, as planned: with the larger sandbox there is no way for the stroller between it and the swings.
- **8 by 6 in a park one block wide and two deep**: it fits, and the park loses its paths.
- **The floor drawn off the last bit of the hash**: that bit is the parity of the digits hashed, and 43 of 59 parks came out poured.

**Proposed, not asked for:** half and half; two children or three; that the swings and the sandbox stop her. The plan had the swings and the sandbox stop nobody ([plan.md](../todo/2026-12-22-minty-ibis/plan.md), section 3); a thing blocks what its model stands on (velvet-magpie) decides it here, by the orchestrating session's brief. The plainer alternative is that she pushes the stroller through both.
