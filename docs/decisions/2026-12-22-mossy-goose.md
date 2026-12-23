# mossy-goose — Some of the crowd wait at the main road's red light, and the rest cross in a gap · 2026-12-23

The player: "jaywalkers are fine -- I guess as long as they time their crossing to not get hit I guess. but let's have some people who stop at the red light so the player gets the hint that the light is red" (inbox #2693 in azure-sparrow). It ends, for the main road's crossings, that nobody of the crowd waits at a traffic light (jolly-penguin-tiny-trout).

## Built

- **Who waits is a walker's nature**, read off its seed and not drawn, so every other roll of the crowd stays as it was: four in ten (`Tuning.CROWD_WAITS_AT_RED`). They stand at the curb facing the road and go on green.
- **The others go over on red in a gap** (`GapInTheTraffic`). It reads what each car says already: its place, its speed and the speed it drives at, its leader and how fast that goes, what holds it, whether it turns, and for one that stands at the light the seconds to its green. Asked once, before the first step, for the line he stands on and his pace, and he keeps both until he is over. They stand at the curb until there is a gap, so on a busy day they give the hint too.
- **Places at a curb** (`CurbPlaces`): two at the curb, two behind, the rest behind the corner, ten in all. Those at the corner stand between the lines the main road's own sidewalk is walked on (26 and 54 px from the curb, of 80), so nobody goes round them, and she passes them down its middle. A test holds that against what counts as walking into somebody.
- **For her along the main road** they step clear of her line and come back; for her on the way to the curb they step to a side.
- With the power out nobody waits. No car asks about a walker at a curb, so none is held up by one; that cars and walkers look at each other is leafy-magpie's.

## Measured

Reds that show her somebody who stands for a second or longer on her screen, her at one corner, four cities and two crossings each (`tests/probes/mossy_goose_reds_with_somebody_waiting.gd`):

| Day | reds with somebody | still there at green | over on green / on red | met by a car on red |
|---|---|---|---|---|
| 1 | 40 of 40 | 40 | 613 / 129 | 0 |
| 4 | 38 of 40 | 39 | 419 / 158 | 0 |
| 8 | 28 of 40 | 20 | 79 / 88 | 0 |
| 12 | 37 of 40 | 35 | 156 / 120 | 0 |

- Before, on day 1 in three cities: 0 of 15 reds, 58 over on green and 239 on red, 86 of them met by a car.
- **The share** stays four in ten. With the places as first built and a wider view, three in ten gave the same count on days 8 and 12. What is missing on day 8 is people, not a higher share.
- **Her way**, people she walks into along the main road past five junctions, day 2, four cities, six walks each, held on her line (`tests/probes/mossy_goose_at_the_light.gd`):

| Line | nobody waits | here |
|---|---|---|
| by the curb | 340 | 372 |
| in the middle | 1 | 1 |
| by the wall | 334 | 314 |

  One walk differs from the next by about 5, so the total by the curb, 32 more over 24 walks, is within the noise. What waiting adds there is small and real: the people of the crossing street she walks into on their way to the curb, about 40 of the 372 against 4. The review counted the same on other cities (606, 4242 and 8086, 12 walks each way by the curb): 20 against 5, about one more a walk past ten corners, while the totals were 148 with the waiting and 177 without. Nearly all the others, on both sides, come toward her in the lane she walks in and do not step out of it. That is not this entry's.
- **The crowd's tick**, the middle one of day 1 in one city, with and without this, in turn, twice: 5.5 and 5.5 ms with, 4.8 and 5.0 without.

## Tried and left

- The first ones 9 px from the curb: the light's post hid them.
- **Places 15 and 37 px from the curb, with whoever walks along the main road going round behind them.** By the curb she walked into 284, but in the middle into 10, where it was 1: the second row stood on the middle line, and those who went round crossed it.
- **Her walk measured with nobody steering her.** Everybody she walks into pushes her off her line, and once a lane is 16 px beside her she meets nobody in it: one city gave 6 against 25 by the curb, and 75 against 50 once she held her line. Two earlier counts of this entry said more than twice as many for that reason.
- A gap asked for one line while he walked over on another, up to 55 px off: 7 of 111 were met by a car on day 1.
- A car counted as past because it would be over the crosswalk in time at its speed: one that then braked for its leader met 4 people in three cities.
- Their place to a fraction of a px: the rest of it kept them steering, and they faced up or down the road.

## Picks, open to the player's overturn

The share; that the others stand until there is a gap; the places and how many there are; that they step out of her way.
