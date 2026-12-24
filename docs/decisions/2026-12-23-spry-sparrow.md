# spry-sparrow — The fire engine stays on a road all the way · 2026-12-23

**The finding** (of the review of pull request #2725, not a note of the player's): day 3's fire could catch on a house front along a pedestrian street, and the fire engine it calls drove to it up the paving. The closest words of the player (PLAYTEST-145, answering where a thing waiting off screen is put), direct quote: "the spawn point follows her but must keep making sense. the firetruck needs to stay on the road traveling to the fire. the biker needs to stay on the sidewalk". Read as: the engine stays on a road all the way.

**The other wish it meets** (PLAYTEST-117, statement 1): the fire is to "be on your way *guaranteed*" on the route chosen that day. So no route gives up its fire for the engine's road.

**What was built.**

- **The engine's road ends short of paving.** Each road it may come by, straight up a street or round the next crossing, ends the engine's own reach short of the first paving on it (`RoadToAStop.short_of_paving()`).
- **A fire on or beside a pedestrian street has its engine where the road ends** (`RoadsToAFront.stops_for()`): at the fire's kerb where a road leads there, else on the nearest street that runs up to a crossing beside the fire, short of the junction box and its crosswalks, and it parks there with its lights as it does at a kerb. No hose and no firefighter is drawn for any fire, so nothing is left behind by the distance.
- **How far that end may be: 340px**, as far as the engine's field is heard, so the cost of standing by the fire still covers the fire's front. In cities 101 to 130, 899 of the 915 fronts short of road have an end that near (the middle of a block is about 290px from one). The other 16 are in one city, on a row of blocks where the streets beside them are gone, their nearest end 356 to 483px off or, for eight, none beside them; the fire is laid on another front.
- **A front with road for the engine comes first.** Of the places a look at her way offers, a front whose street has road for the engine is taken before one that has not, where it is of the same tier (a unit's that has not drawn, or a drawn one's) and no more than a block further to walk (`WalkSiting`). The fire lit at dusk and day 8's burnt building, neither of them on her way, stand only on fronts with road (`RowGround.tiles_for()`).
- **Which fronts have road** (`RoadsToAFront.is_short_of_road()`): all but those a pedestrian street's paving cuts off within `ROOM`, 1024px, with no such length of road on the other side.

**Why 1024px.** It is what the engine's warning takes of one side, wherever she sees the fire from: the view's whole width with her as far up the road as the fire still shows, the engine as it is drawn, the road the warning wants open for the badge's second and a tile, and what the engine keeps off the paving. One side is enough, since the engine takes the side that has a place. The 660px first built, kept on both sides, was explained as the road the warning asks of a side and was not that; what it bought was that one side always had a road. `tests/test_roads_to_a_front.gd` fails with 8px less and with a tile more.

**The picks, open to the player's overturn.**

- **The fire stands on the pedestrian street where her way offers no front with road as near, and the engine stops at the street's end** (the orchestrating session's pick). The plainer alternative was built first and set aside: no fire on or within 660px of a pedestrian street, which cost the meeting on 7 of the 284 walks below and gave it on one.
- **No more than a block further, and of the same tier** (the builder's), read for "wherever her route offers such a front". Taking the front with road wherever one look offered one was measured first: on one walk it stood 1200px further on, on a street she did not take, and on another a drawn unit's front was taken off her way.

**Measured** with `tests/probes/spry_sparrow_engine_road.gd` over the review's walks, cities 101 to 130, day 3: the longest and the most paved route of every branch.

| | before | no fire near paving | now |
|---|---|---|---|
| walks | 284 | 284 | 284 |
| fire sited on her way | 278 | 275 | 278 |
| fire seen, and its engine came | 215 | 209 | 215 |
| the same, on the 56 walks with 10 or more paved cells | 47 | 42 | 47 |
| fire on paving | 11 | 0 | 11 |
| engine over paving, driving or parked | 10 | 0 | 0 |
| engine parked at a road's end in a junction box or on a crosswalk | | | 0 |
| fire lit at dusk on a day with no walk (on paving) | 30 of 30 | 30 of 30 | 30 of 30 (0) |

"Before" is the branch with its checks off and "no fire near paving" the first build, both the review's figures. The ten engines of a fire on paving stop 169 to 293px from it, near enough for one screen to show both. On these walks the preference for a front with road moves no fire.

Asked beside a sample of every city's fronts, with her level with the fire and 300px to either side: 6 of 3172 asks beside fronts with road have none for the engine at that moment, and 7 of 431 beside the others, something of the day standing in it; the engine is asked for again as she walks.

**The scan at dawn.** Each street is asked once whether it meets paving and, where it does, once how far its road runs, in place of 41 tiles for every front. In ten cities, one after the other on one machine, the fire's scan takes 63 to 108 ms and the same lane's scan for a row that burns nothing 58 to 99 ms, 0 to 17 ms apart; the first build's took about 2.5 times as long.

Pictures of one fire before and now, and the engine driving in, are in [spry-sparrow-engine-on-a-road-2026-12-23](../evidence/spry-sparrow-engine-on-a-road-2026-12-23/README.md).
