# mossy-goose — Some of the crowd wait at the main road's red light, and the rest cross in a gap · 2026-12-23

The player: "jaywalkers are fine -- I guess as long as they time their crossing to not get hit I guess. but let's have some people who stop at the red light so the player gets the hint that the light is red" (inbox #2693 in azure-sparrow). It ends, for the main road's crossings, that nobody of the crowd waits at a traffic light (jolly-penguin-tiny-trout).

## Built

- **Who waits is a walker's nature**, read off its seed and not drawn, so every other roll of the crowd stays as it was: four in ten (`Tuning.CROWD_WAITS_AT_RED`). They stand at the curb facing the road and go on green.
- **The others go over on red in a gap** (`GapInTheTraffic`). It reads what each car says already: its place, its speed and the speed it drives at, its leader, what holds it, whether it turns, and for one that stands at the light the seconds to its green. Asked once, before the first step. They stand at the curb until there is one, so on a busy day they give the hint too.
- **Places at a curb** (`CurbPlaces`): two at the curb, two behind, the rest behind the corner. At most ten to a curb. The middle of the sidewalk and the main road's own sidewalk behind them stay wider than her 28 px, which a test holds.
- Whoever walks along the main road goes round behind them; told to make way they step to a side.
- With the power out nobody waits. No car asks about a walker at a curb, so none is held up by one; that cars and walkers look at each other is leafy-magpie's.

## Measured

Reds that show her somebody who stands for a second or longer in her picture, her at one corner (`tests/probes/mossy_goose_reds_with_somebody_waiting.gd`):

| Day | reds with somebody | still there at green | over on green / on red | met by a car on red |
|---|---|---|---|---|
| 1 (three cities) | 15 of 15 | 15 | 211 / 61 | 0 |
| 4 (three cities) | 15 of 15 | 15 | 126 / 74 | 0 |
| 8 (six cities) | 25 of 30 | 20 | 57 / 48 | 0 |
| 12 (six cities) | 28 of 30 | 24 | 100 / 88 | 1 |

- Before, on day 1 in the same three cities: 0 of 15 reds, 58 over on green and 239 on red, 86 of them met by a car.
- **The share**: three in ten gives the same count on days 8 and 12 (25 and 28 of 30), none at all 15 of 15 on day 1 and 5 of 15 on day 8. What is missing on day 8 is people, not a higher share.
- **Her way**: along the main road past five junctions on day 2, by the wall, in the middle and by the curb, she walked into 1, 36 and 3 people, before 1, 34 and 2; in the middle something solid stopped her in both. Up to the curb of a red light, nine times, nobody. Taken before the places moved 6 px back from the curb.
- **The crowd's tick**, the middle one of day 1, twice each, one after the other on a busy machine: 5.9 and 4.8 ms before, 5.7 and 5.9 here.

## Tried and left

- The first ones 9 px from the curb: the light's post hid them.
- A car counted as past because it would be over the crosswalk in time at its speed: one that then braked for its leader met 4 people in three cities. It counts only with nothing before it to brake for.
- Their place to a fraction of a px: the rest of it kept them steering, and they faced up or down the road.

## Picks, open to the player's overturn

The share; that the others stand until there is a gap; the places and that they are at most ten.
