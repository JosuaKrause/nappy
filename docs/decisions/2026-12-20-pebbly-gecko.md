# pebbly-gecko — The last car of a queue stops before the junction · 2026-12-21

pebbly-gecko's one item. **Nobody asked for it**: the builder of curly-marmot's step W2 found it (pull request #2478). Built on the new streets of golden-pelican (pull request #2511).

## Why it happened

**The room behind the car in front was counted a car's length too large.** `Crowd._can_clear_the_box()` added up the distance from a car's nose to the box, the box, and the least gap of 66 px, and compared the sum with `gap_ahead()`. That gap runs from the middle of one car to the middle of the next, so the road between them is 52 px less. The rule against an event figure measured from the nose and was right. The item's guesses were both true: the car in front *was* counted as room, and one still rolling was counted as rolling further than it does.

By hand, a car standing for a figure with its middle 0 to 130 px past the box, in steps of 10, on both directions of the game's streets (boxes of 240 px going up or down the screen, 288 going across): the next car waited at the line up to 30 px and stood clear of the box from 100, and between them it stood in the box, wholly inside it at 40. **On the main road that is every full queue**: four cars fit between two lights, the fourth stands 62 px past the box behind it, and the fifth stopped with its tail in the junction.

## What was built

- **The sum is one function**, `CarStrategy.has_room_past_a_box()`, with the car's length in it.
- **The way the car in front still rolls** counts as room no further than one headway of its speed, as before, and no further than it rolls while it eases to a stand. With the headway alone a car behind one rolling up to 70, 80 or 90 px past the box still went in.
- **A car put back into the crowd is asked the same sum**, and so is not put down in a box behind a queue. One whose every roll was refused comes in behind the last car, short of the box where it can still stop at the line.
- **A car let into a box is recorded for placements on the same tick** (`TrafficIndex.hold_box()`).
- **A car that turns round in the street before a box is not asked whether it could clear the box**, from the moment it commits to the turn and not only on its arc.

## Measured

Eight crowds of three minutes on eight generated cities, days 1 to 14, four of them with her crossing the main road at a crosswalk and standing six seconds in its lane (`tests/probes/pebbly_gecko_cars_in_a_box.gd`):

| | before | after |
|---|---|---|
| car-seconds slower than 20 px/s with any part in a junction box | 650 | 3 |
| such stands; of 20 s or more; the longest | 85; 5; 60.6 s | 5; 0; 1.1 s |
| car-seconds standing anywhere | 9668 | 8381 |
| stands anywhere of 20 s or more; the longest | 33; 168 s | 0; 18.6 s |
| cars standing for a minute or more at the end | 6 | 0 |
| cars through a junction along the main road | 1435 | 1359 |
| over the main road | 406 | 501 |
| everywhere else | 1513 | 1853 |
| turned round; put back in at the crowd's edge | 37; 1177 | 48; 1306 |
| ticks with two crossing cars inside each other in a box | 0 | 0 |

Of the 650 seconds, 511 were cars that drove in behind too little room. The rest had no car ahead when they could last stop, or had never been outside the box: with the first fix in, every one of those traced was a car put down there.

Over the first minute of twenty more cities (`tests/probes/golden_pelican_lane_traffic.gd`) cars stood 33.7% of the time where they stood 33.2%, and on day 9 of six, with its streets closed, 25.3% where 25.5%; no two crossing cars were inside each other in a box on either.

**What she meets.** The main road carries 5% fewer cars and the streets over it and beside it a fifth more. The noise of standing beside the main road is the same on the mean of eight cities (6.6 points a second), and the dearest of eight crossings of it costs 25.0 points where it cost 28.4.

## Tried on the way

- **The car's length alone** halved the seconds in a box (297) but raised those with the whole car in it (39 to 144): what was left were cars put back into the crowd behind the longer queues. So placements ask too.
- **Placements without the car just let in** put a car across one entering its box on the same tick: 45 ticks of overlap on one city of twenty, and 25 in one of the eight crowds, where before there were none.
- **The right sum without the street turn-round's exception**: two cars turning round before a junction shut to both took each other's booked landing for the car in front and stood at their lines for good. `tests/test_crowd_on_the_players_streets.gd` caught it.

## Chosen, open to the player's overturn

- **The fifth car waits at the line though its light is green**, as the box rule says. The plainer alternative is the junction as it was.
- **A car put back in waits at a box's line** rather than taking the first roll that stood on a street.
- **The main road's 5%** is left. Giving it back needs cars closer together or a longer green, which are other settings and other questions.

## Seen, not changed

- A car already in a box stands there if another lands in front of it from a turn or is put down there: the few stands left, each about a second.
- An ordinary street's car gives way to her at the crosswalk on a box's far side, and by the code stops short of that paint, which is inside the box. The record freckled-swan's walk over a street at a crosswalk has 312 car-seconds in a box. That is the courtesy at a crosswalk, not a queue, and an event car holds at the box's line for the same crosswalk (`GiveWay.waits_past_the_box()`).

## Evidence

`docs/evidence/pebbly-gecko-a-queue-past-a-junction-2026-12-21/`: the fifth car of a queue at a light, before and after, and the eight crowds' counts.
