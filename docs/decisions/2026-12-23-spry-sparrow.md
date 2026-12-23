# spry-sparrow — The fire engine stays on a road all the way · 2026-12-23

**The finding** (of the review of pull request #2725, not a note of the player's): day 3's fire could catch on a house front along a pedestrian street, and the fire engine it calls drove to it up the paving. The closest words of the player (PLAYTEST-145, answering where a thing waiting off screen is put), direct quote: "the spawn point follows her but must keep making sense. the firetruck needs to stay on the road traveling to the fire. the biker needs to stay on the sidewalk". Read as: the engine stays on a road all the way.

**What was built.**

- A front that burns is refused on a pedestrian street, and near one along its street: no precinct paving within `RowGround.ENGINE_ROOM` (660px) either way, the box a precinct crosses the street in included. It is asked in `RowGround`, so day 3's fire, the fire lit at dusk on a day she wins without having met it, and day 8's burnt building where the run recorded none all follow it.
- Each road the engine may come by, straight up its street or round the next crossing, ends the engine's own reach short of the first paving on it (`RoadToAStop.short_of_paving()`), so no road is accepted that drives over paving.

**The picks, open to the player's overturn.**

- **Fires keep off pedestrian streets** (the orchestrating session's pick). The plainer alternative is that a fire catches where it did and the engine stops on the road at the pedestrian street's end.
- **A fire keeps 660px from paving along its street too** (the builder's). 660px is the road the engine's warning asks of the side it sends it from: half the view's width, the engine's half length and the road open on past it while its badge is up. The plainer alternative is to refuse only the fronts on paving, which was measured first: the engine parked beside a paved box stood half a tile over it (9 of the engines sent in the 40 cities), and one walk of the 40 lost its engine, the only road without paving being shut by something standing in it.

**Measured** with `tests/probes/spry_sparrow_engine_road.gd` over 40 cities (seeds 1 to 40), day 3, the branch with both checks switched off against the branch:

| | without | with |
|---|---|---|
| days with a fire | 40 | 40 |
| sited on her way (the rest lit at dusk) | 39 | 39 |
| walks on which she saw it and the engine came | 38 of 38 | 38 of 38 |
| fire on paving, on the walk | 2 | 0 |
| engine over paving, on the walk | 2 | 0 |
| fire's distance off her way, px (median, mean, max) | 18, 35, 438 | 18, 34, 438 |
| fronts a fire may catch on | 32879, 462 on paving | 30985, 0 on paving |
| engines sent over paving, stood beside sampled fronts | 500 | 0 |
| sampled fronts with no road for an engine | 25 of 5110 | 8 of 4444 |

The fronts with no road left are ones something of the day shuts in, which the fire burns without its engine beside, as it did before.

Before and after pictures of one city (seed 15) are in [spry-sparrow-engine-on-a-road-2026-12-23](../evidence/spry-sparrow-engine-on-a-road-2026-12-23/README.md).
