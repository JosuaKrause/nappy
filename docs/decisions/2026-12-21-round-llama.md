# round-llama — The opening shot's streets have their people and their cars all the way · 2026-12-22

round-llama's one item, in one pull request with pebbly-newt, tall-penguin and dotted-koala. The player saw the intro go from the park's crowd to nothing to too many people before her home (inbox #2566 in fluffy-koala).

## Why the streets were empty, then too full

**The crowd lives in a box, and the box outran its walkers.** It is 1600 px a side and stands where the camera looks. As the shot began it jumped from her door to the park, so every walker was outside it and was put back in at its edge, 800 px or more from the camera, at 46 to 74 px a second against the camera's 669. For the first second and a half nobody reached the picture; then the camera ran into the ones waiting at the edge, ran out again, and stopped at her door, where they had gathered.

**A slower camera does not cure it**: any speed worth watching is faster than a walker.

## What was built

- **While the shot runs the walkers belong to the ground** (`StreetsComingIn`, `Crowd.seat_walkers_for_the_shot()`). Under the black every street of the box gets its people; from then on each piece of street gets its own as the box comes to it, well out of view, as many as a morning puts on it. A walker the box has left waits to be seated again, and a few are made over the day's count while none is free. They go at the hand-over, out of sight only.
- **At most six seats are asked for a tick**, found or not, since a street that comes in owes a few dozen at once.
- **Nobody walks where she comes out** until her door has shut (`CityMap.doorstep_tiles()`).
- **A skip** cuts the view, so everybody is placed anew round her door as a morning places them.
- **The day's obstacles stand before the crowd's people and cars are put down**, so nobody is put on the ground a parked van takes. They came with woolly-lynx (the obstacles on the way).

## The cars, which the slower camera lost

At 300 px a second four of sixteen cities, all with the way from the north, had a car in view for only 0.30 to 0.38 of the way. **The first reading was wrong in part**: the ground kept free of cars round her home is larger with more seconds left and does reach the camera's own way from the north, but what emptied the way was that nothing refilled it. That ground lets go of the seated cars it covers, and a new car was seated only in place of one that was no use any more. City 8 had a single seated car from its first tick on. And with every second ahead equally empty the crowd always asked for the nearest, which has hardly a spot that is not on the screen already.

**Now a car is seated whenever one of the next two seconds has fewer than two in view**, up to the shot's 24, and the second asked for is rolled among the emptiest. The ground kept free is as it was, so the promise that no car stands in her home's picture is too.

## Measured

`tests/probes/pebbly_newt_pan_people.gd`; "in play" is the mean of fresh crowds of the day put round the same place. The table with its commits is in `docs/evidence/pebbly-newt-the-whole-intro-2026-12-22/`.

| | before, 20 cities | now, 40 cities |
|---|---|---|
| people in view on the way, beside in play | 5.3 of 11.8 | 11.7 of 12.4 |
| places with nobody where play has 3 or more | 87 of 300 | 2 of 1317 |
| people in her first picture as the shot ends, beside in play | 15.2 of 11.6 | 11.5 of 10.6 |
| walkers or cars that appear or vanish in view | 0 | 0 |
| share of the way with a car in view, lowest and median | 0.75, 0.78 | 0.71, 0.78 |

The share counts the last two seconds or so, when the view closes on her home and no car may be in it. In 20 cities no car stood in that picture.

**The home's count was first read against a reference that said nothing**: the probe rolled the same four crowds in every city, and her home is one place in all of them. With the city's own rolls and 24 crowds the first 20 cities had 1.9 people more than in play and the next 20 as many, so the 1.9 were chance.

## Left as it is

- The first second of the way shows about a tenth fewer people than play has there.
- A seated car's way is predicted straight on, so one that turns is not where it was placed for.
