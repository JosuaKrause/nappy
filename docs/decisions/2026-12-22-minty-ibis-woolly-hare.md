# minty-ibis — A park has a middle, flower beds, trash cans and lamps · 2026-12-23


Steps 5 to 8 of the entry's rule as far as the record minty-ibis-mossy-ibis left them, and with them steps 19b (the park lamps and bins, not the gateposts) and 19d (the flower beds, not the playground's pieces) of spotted-moose.

**The player's words**, direct quotes: "what happened to parks with hedges and fountains and stuff?" and "park benches and playgrounds should go next to paths..." (inbox #2672 in round-heron). Of the pictures of this build beside the one before: "I prefer the right one (with flower beds and lamps, too)"; "small parks look good, too, honestly all variations can go in"; "well the small parks only if there is still a reason in the game for them to show up" (inbox #2735 in pebbly-hawk).

**Built.**
- **What stands in a park's middle** is drawn from the city's seed (`CityMap._middle_of_the_park()`): two parks of five a fountain, one a statue, one a round bed, one nothing. It stands where the paths meet and moves no path and no sand, so no tile of a city changes and a saved run goes on.
- **`ParkFurniture` stands all of it**, in this order: the middle, the open lawn, the benches with those round the middle first and the straightest places before the others, the lamps, the trash cans, the beds, the trees. Her way stays free past everything solid, her 28 px width and 4 px more (`ParkLayout.HER_WAY`, the one number of the rule), and a bench stood back before a middle takes the whole px away from it; a can and its bench are one thing to walk round. Lamps come before cans and beds because a lamp has few places and they have many.
- **Lamps** 6 px off a path, any two 190 px apart or more, no lantern over the sand or a bench. They hear the street lamps' own switch (`StreetLamps`) and are composed of the same light (`LampLight`, taken out of `FixtureSprite`).
- **Beds** 8 px off every path and the sand, **trash cans** at the end of every second bench: the streets' picture with little in it. No can stands on the streets yet (spotted-moose, the bin stands nearly empty).
- **The fountain's water** goes round in six pictures of 0.11 s, and is drawn only near the view and only when its picture changes (`FountainWater`).
- **Whoever chases her comes round a fountain and a statue**, which are on the map's record of solid bodies once the day is planned.
- **Whatever a day puts into a park** keeps off all of it by the one rule there is (`ParkGroundRule`), and a fountain and a statue hide a thing as a tree does.

**Found on the way, and mended where it came from.**
- Two spoilers of one park could stand on neighboring tiles, where the park's things leave two cells only the tiles at their common border. Each cell keeps 64 px from what stands already.
- A spoiler took the least hidden tile of its cell before a free one beside the cell, and one leaf blower of 973 things stood 37% behind a tree. In sight beside the cell comes first now.
- The parks' people gave up after 24 tries for a place beside a path, and the first pair without one ended the search: a park of four blocks stood 15 people for 20. With 60 tries the large parks of twenty cities have 93 people standing, for 82 before this change.
- In one small park of 121 the squirrels kept the ground of every bench, so nobody could sit. The group stands elsewhere on the lawn where its first place does that.
- On day 12 a walk that ended right behind a bench went through it. It is led round now.
- A lane of exactly her width held her: a bench stood back before a statue was 28.000 px from its foot, and holding the key along the lane she stayed there (the review: 24 of 24 starts, such a lane in 25 of 30 statue parks). The walks through the parks had not met it. `tests/test_park_lanes.gd` walks her own body through the narrowest lanes beside a statue, a fountain and a bed.

**Measured.**
- Twenty cities, 68 parks (`tests/probes/minty_ibis_what_stands.gd`): no two solid things nearer than her way. The 59 smaller parks, nearly all of one block: 20 fountains, 16 statues, 13 round beds, 10 with nothing; 1.4 lamps on average (25 with two, 27 with one, 6 with none, one larger with five), 53 cans. The nine of four blocks: six or seven lamps each.
- What the margin costs over those 68 parks, beside her bare width: benches 254 for 253, lamps 142 for 144 (6 small parks with none for 2), beds 70 for 71, cans 87 for 90, trees 982 for 968.
- Her walks from side to side of every park by the game's own `Stroller`, three cities, days 3 and 11 (`tests/probes/minty_ibis_park_walks.gd`): 180 of 180 arrive, she never stands, no two things nearer than her way, the day's among them.
- A chaser right behind her ran over a fountain or a statue on 1 of 96 walks through a park that has one. Put on the record of solid bodies, 0 of 96. A charging dog sent at her from behind one comes round it and reaches her 31 times of 32, after 5.2 s for 0.9; one that waits there does not see her past it (0 of 32), as past the fountain and the statue of a quiet square.
- Day 12, five cities: no step of anybody on anything solid; she is out after 2.3 to 3.7 s and the tape closes after 12 to 46 s.
- A run saved by main (6f12e9db4, save format 6) on day 4 in a city with six such middles goes on on day 4 at her door, 2055 px from the nearest thing of a park. A run always goes on at her door, so she never stands in one.
- The cost beside main, eleven parks of three cities in view, twice each in turn: 28 to 36 draws a frame for 28 to 32; 3.9 to 4.8 ms a frame for 3.9 to 4.9; the first frame of a park 88 to 131 ms for 87 to 111, on a busy machine; 71.4 MB of pictures for 71.4; the dressing at dawn within the spread.
- 168 used parks, 973 things of the day without the playgrounds (`tests/probes/minty_ibis_used_parks.gd`): none nearer than her way to anything solid, one another included, none hidden by more than a tenth.
- Events a day beside main, six cities, days 1 to 14, every second park used from day 3 on: every row stands as often on every day, but for day 2, with 135 leaf blowers for 136, and day 14, with 57 street musicians for 58. The sidewalk and the lessons she reaches are the same on the days walked (2, 5 and 11), and the tiles of park and square 3061 for 3059, 3042 for 3038 and 1757 for 1754.

**Tried and left.**
- **2 px of margin:** she passes a 30 px lane straight and is held in it while leaning into a side, since the pram reaches 17.9 px to the side she leans to and her body 14 px to the other.
- **A wider open place** where a middle needs one: no park of one block in twenty cities had room, since the sand begins at its edge, and the large ones have the widest there is. The code went. It is in the item on what a park is given, with the larger fountain.
- **Lamps 60 px apart** gave 1.7 a small park and two standing one behind the other.

**Proposed, not asked for:** which middle how often, the 4 px her way has over her width, the 190 px between lamps, a can at every second bench, a bed for each block's worth of ground and four at the most, and that a chaser runs over a bench, a can and a bed and comes round the two high things. That today's parks of one block have middles until the sizes of tiny-finch come is the orchestrating session's reading.
