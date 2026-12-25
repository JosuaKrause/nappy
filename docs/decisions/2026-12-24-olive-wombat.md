# olive-wombat — The opening shot's cars are laid out once · 2026-12-25

The intro's half of "The intro camera movement is very laggy on the phone now but then it gets better when the game starts but also later starts lagging again" (inbox #2808 in grassy-pelican), built the way the player asked for: "why do we need to guess for placement anyway? can't we precompute this?" and "well I was hoping for a more general solution but if it improves the intro that's at least something" (inbox #2819 in spotted-otter).

## Why it stuttered

The camera of day 1's opening shot outruns the traffic, so the shot supplies cars of its own. While one of the next two seconds was short of two of them, every tick made up to 30 whole cars to find one spot, and began again on the next tick when none passed. On the way that is nearly every tick, for about a dozen cars in the whole shot.

## What was built

- **A table of places** (`LanePlaces`): along each lane, where one kind of the crowd may be put down today. The rules are the mover's own (`LaneMover.may_be_put_down_on()`), asked of one mover that is in no crowd, so the table and a placement cannot come to differ. Every rule asks for the tile and none for the px in it, so each tile is asked about once and its answer kept until the day's record or a body moves. A place is drawn between two bounds with one roll, every open px as likely as the next. It serves cars and walkers; the shot's cars are its one user, and sunny-ibis (the crowd's places are worked out once, and whoever walks or drives keeps to a plan) gives it to the rest.
- **A timetable of the whole way** (`PanTimetable`), laid out under the black: for each fifth of a second up to five cars that are in the picture then, each with its lane, its speed and the moment it is put down out of sight. As its moment comes an entry is asked about once: whether fewer than two of the shot's cars will be in view, and whether another car is on the spot or in the junction. A refused one is gone, and a later one stands for the same seconds.
- **The crowd knows a camera's way and no shot** (`CameraWay`, answered by `OpeningShot.way_past_the_cars()`).
- **Gone**: the rolling before the shot and during it, and the box narrowed for it (`CrowdField.seat_within()`).

## Measured

Five cities (1362152294, 4242, 166299, 1717 and 60), headless, main and this in turn, twice each, on a machine that other work kept busy, so that both sides are slower than alone; a tick is 33 ms.

| | main | this |
|---|---|---|
| The shot's cars, all ticks of a shot together | 4.5 to 7.4 s | 0.019 to 0.030 s |
| the worst tick of them | 20.5 to 61.4 ms | 0.6 to 2.4 ms |
| laying them out or seating them under the black | 322 to 714 ms | 110 to 205 ms |
| The whole crowd's tick, 99th percentile | 28.5 to 51.7 ms | 12.4 to 27.5 ms |
| Cars in view on the way, mean | 1.57 to 1.74 | 1.51 to 1.77 |
| share of the way with a car in view | 0.69 to 0.73 | 0.69 to 0.73 |
| most at once | 3 to 5 | 4 to 6 |
| cars that appear or vanish in view, or stand in the picture of her home | 0 | 0 |

With the window turned as a phone held upright, three of the cities give the same (0.022 to 0.024 s against 5.0 to 6.2 s, 1.56 to 1.76 cars against 1.50 to 1.69): the turned view shows the same piece of the city. Cars stand in the park's picture from the first frame, where main has none for the first two to three seconds.

It is not measured on a phone.

## Tried on the way

- **A car planned as late as it is out of sight, wherever that is**: three of four were refused, all because the spot was in a junction another car held. Where the junctions are is known ahead, so a car is planned to stand short of one.
- **Three in view in place of two**, once nothing was refused: 2.0 cars in the mean, more than main shows.
- **Fewer tries on every tick, or a try on every tenth**: it guesses still, and leaves more of the way empty.

## Picks open to the player's overturn

- As many cars as before, two asked for at a time.
- A car whose spot is taken is left out, so now and then the picture is without one for a moment, as before.
