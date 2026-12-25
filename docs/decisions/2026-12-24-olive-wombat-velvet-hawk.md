# olive-wombat — The crowd's step asks less · 2026-12-25

The player, of their phone: "The intro camera movement is very laggy on the phone now but then it gets better when the game starts but also later starts lagging again. Should I create a performance profile dump" (inbox #2808 in grassy-pelican). The crowd's step is the largest part of a frame there. This is the short half of that work: take away what a step asks for nothing, and move nobody otherwise. The way of keeping a path until something happens (sunny-ibis) is designed beside it, and olive-wombat stays open.

## Measured

`tests/probes/lag_steps.gd`: the way of the player's own frame record replayed in the real main scene, headless, with `main` and this work taking turns of 24 ticks inside one run, so that the machine's load (5 to 9 on 24 threads) falls on both alike. The whole crowd tick.

| | runs | middle tick, `main` / here, ms | by cycle |
|---|---|---|---|
| day 1, about 34 cars in | 6 | 12.10 / 10.96 | 10 in 100 cheaper (give or take 3) |
| day 1, before the cars are let in | 6 | 7.64 / 6.64 | 15 cheaper (give or take 7) |
| day 5, up to 26 cars | 1 | 8.92 / 8.03 | 10 cheaper (give or take 5) |

The estimate the work started from was 15 to 17 in 100 (the record of the measurement is on the branch `investigate-what-a-step-of-the-crowd-asks-again`); what is measured here is less.

**Nobody moves otherwise.** Every agent's place, speed and heading, digested every 100 ticks, are the same as on `main` over the whole replay of days 1, 5 and 13, two seeds each.

## Taken away

- **A walker nobody sees keeps no picture**, only whether he steps and the way of his last step (`AgentLook.advance_unseen()`); one who stands is still worked out every tick, since he may be turned to the road without a step. No stride is taken and no facing computed for the rest, which are most of the crowd.
- **Only a car is asked about figures parked in the road and about having nowhere to turn.** A walker answers no to both.
- **Whether somebody has left the crowd's box** is asked only of who is not well inside it.
- **The keep-out check** is called only for a step that leaves the tile it started on.
- **Parked figures are a list of their own** (`SeparationPass`), which every driving car asks and most ticks find empty.
- **Who is touched, struck or hooted at** is asked from the list of walkers and the list of cars, so nobody is asked its kind, and the cars only while she is on the road.
- **A day with no pocket works out no tile** (`CrowdPockets.has_any()`).

## The walker's picture: keeping the last step, not nothing

The measurement's own patch dropped the whole picture of a walker off the screen. That leaves whoever comes to a stand out of view facing whatever he faced when he was last seen, which the pictures of somebody off the screen are kept to prevent (the record merry-walrus-frosty-dolphin). Keeping the last step costs nothing measurable beside it: the two builds took turns in one run, three runs, and came out 13 and 12 in 100 cheaper than `main`, each give or take 5 or 6.

Held against a look told of every tick, on every tick a walker was on the screen over days 1 and 5: no walker faces another way, and on day 5 one tick in 17,000 has one walking where the other stands. The dropped-whole picture reads the same in these replays, since hardly anybody comes back into view standing (none of 237 on day 1, one of 112 on day 5); the last step is kept for the case the replays did not meet.

## Left

- **The curb's count asked first.** It would take the count of the ticks a walker need not look into his strategy, which four of the curb's own ways in would then have to reset. The call it saves is 0.03 ms a tick, measured alone.
- **Who has stood still.** Looking at 44 standing figures is 0.025 ms of the gathering's 0.14, and skipping the look needs every mover to say that it has moved; the rest of a gathering would need its lists kept up rather than rebuilt. Not small.
- **The look ahead on one further tile.** Not the same answer without keeping track of everything that can shut a tile under somebody: bodies, holds, closures and a walker's own answer at a door. A body put down three tiles ahead is met today at the next tile's look, which walks the whole way. Left as it is.
- **What the halo asks each frame** is outside the crowd's step.
