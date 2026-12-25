# olive-wombat — The crowd's step asks less · 2026-12-25

The player, of their phone: "The intro camera movement is very laggy on the phone now but then it gets better when the game starts but also later starts lagging again. Should I create a performance profile dump" (inbox #2808 in grassy-pelican). The crowd's step is the largest part of a frame there. This is the short half of that work: take away what a step asks for nothing, and move nobody otherwise. The way of keeping a path until something happens (sunny-ibis) is designed beside it, and olive-wombat stays open.

## Measured

`tests/probes/lag_steps.gd`: the way of the player's own frame record replayed in the real main scene, headless, with `main` and this work taking turns of 24 ticks inside one run, so that the machine's load (5 to 9 on 24 threads) falls on both alike. The whole crowd tick.

| | runs | middle tick, `main` / here, ms | by cycle |
|---|---|---|---|
| day 1, about 34 cars in | 6 | 12.10 / 10.96 | 10 in 100 cheaper (give or take 3) |
| day 1, before the cars are let in | 6 | 7.64 / 6.64 | 15 cheaper (give or take 7) |
| day 5, up to 26 cars | 1 | 8.92 / 8.03 | 10 cheaper (give or take 5) |

The estimate the work started from was 15 to 17 in 100 (the record of the measurement is on the branch `investigate-what-a-step-of-the-crowd-asks-again`); what is measured here is less. **Nothing here was timed on a phone**, and the times are from before the pockets' rectangle (below), which leaves out tile work the timed build still did.

**Nobody moves otherwise.** Every agent's place, speed and heading, digested every 100 ticks, are the same as on `main` with the fire truck at its real size in it, over the whole replay of days 1, 5 and 13 on two seeds each, day 9 of city 777, day 14 of 4242 and day 11 of 90210.

## Taken away

- **A walker nobody sees keeps no picture**, only whether he steps and the way of his last step (`AgentLook.advance_unseen()`); one who stands is still worked out every tick, since he may be turned to the road without a step. No stride is taken and no facing computed for the rest, which are most of the crowd. **The stride and what he does while he stands (`StandingMotion`) pause off the screen** and go on from where he was last seen, so he can come in with both feet down, looking ahead, or in the pose he was last seen in, where a look told of every tick would have his weight on one leg or his head turned. It happens two tiles off the screen.
- **Only a car is asked about figures parked in the road and about having nowhere to turn.** A walker answers no to both.
- **Whether somebody has left the crowd's box** is asked only of who is not well inside it, which the step settles with one look, made once (`CrowdField.is_well_inside()`).
- **The keep-out check** is called only for a step that leaves the tile it started on.
- **Parked figures are a list of their own** (`SeparationPass`), which every driving car asks and most ticks find empty. A vehicle at its real size is several bodies in the pass, and parked, each of them is in the list.
- **Who is touched, struck or hooted at** is asked from the list of walkers and the list of cars, so nobody is asked its kind, and the cars only while she is on the road.
- **A car nowhere near a pocket works out no tile** (`CrowdPockets.may_hold()`, the rectangle round every tile the day's seals have shut in). Most days have some (23 of 28 counted over days 1 to 14 on two cities), so asking only whether there is any saves nothing on them.

## The rectangle round the pockets

Counted over seven replays of 2,150 ticks, the share of a car's asks that fall outside the rectangle and work no tile out: all of them on day 1 (two cities), day 13 and day 14, 62 in 100 on day 11, 21 in 100 on day 9 and none on day 5, whose pockets lie far apart and whose rectangle covers most of the city; 71 in 100 of the 1.65 million asks together. An ask inside it pays one look more than working the tile out at once would. **Not built:** a rectangle to each pocket, which would serve the days whose pockets lie apart, at the price of a list to walk where one look now answers.

## The walker's picture: keeping the last step, not nothing

The measurement's own patch dropped the whole picture of a walker off the screen. That leaves whoever comes to a stand out of view facing whatever he faced when he was last seen, which the pictures of somebody off the screen are kept to prevent (the record merry-walrus-frosty-dolphin). Keeping the last step costs nothing measurable beside it: the two builds took turns in one run, three runs, and came out 13 and 12 in 100 cheaper than `main`, each give or take 5 or 6.

Held against a look told of every tick, on every tick a walker was on the screen over days 1, 5 and 13 on two seeds each and days 9, 14 and 11 as above: no walker faces another way. Whether he walks or stands reads as on `main` on all of them but day 5, where one tick in 17,000 to 22,000 has one walking where the other stands (days 9 and 14, and day 13 on the second seed, differ from the look told of every tick on `main` and here alike). Asked of every walker off the screen on every tick of day 5 what he would show if he came into view just then, 52 of 305,346 asks face another way, 27 of them of somebody standing, and those looked at are nearly all the one tick on which he arrives (counted in the review, on the work's first form). The dropped-whole picture reads the same in the replays, since hardly anybody comes back into view standing (none on day 1, one on day 5); the last step is kept for the case the replays did not meet.

## Left

- **The curb's count asked first.** It would take the count of the ticks a walker need not look into his strategy, which four of the curb's own ways in would then have to reset. The call it saves is 0.03 ms a tick, measured alone.
- **Who has stood still.** Looking at 44 standing figures is 0.025 ms of the gathering's 0.14, and skipping the look needs every mover to say that it has moved; the rest of a gathering would need its lists kept up rather than rebuilt. Not small.
- **The look ahead on one further tile.** Not the same answer without keeping track of everything that can shut a tile under somebody: bodies, holds, closures and a walker's own answer at a door. A body put down three tiles ahead is met today at the next tile's look, which walks the whole way. Left as it is.
- **What the halo asks each frame** is outside the crowd's step.
