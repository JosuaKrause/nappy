# sunny-ibis — A walker nobody sees goes on by a plan · 2026-12-25

The player, of the lag: "most of the time a movement path doesn't change. you can compute it once. you only need to recompute it if something unexpected happens" (inbox #2819 in spotted-otter). This is the first step of the design made for it (`docs/todo/2026-12-25-sunny-ibis/plan.md`): the walkers off her screen, inside the tile they are in. The cars, a plan over many tiles and the traffic's own pass are its later steps, and the entry stays open for them.

**What it is.** At the end of a whole step a walker nobody sees works out for how many ticks no question of the step can get another answer: until the edge of his tile, the edge of the crossing or block he is in, or a figure on his way (`LanePlan`, laid by `WalkerStrategy.lay_a_plan()`). Until then he is moved on by the same sum as before, on every tick and in the crowd's order, and asked almost nothing. Whatever happens to him ends the plan (`LaneMover.end_the_plan()`), and he takes the whole step on that tick.

## Measured

`tests/probes/lag_steps.gd`, mode `plans`: the way of the player's own frame record replayed in the real main scene, headless, the crowd with plans and without taking turns of 24 ticks inside one run. The whole crowd tick, of seed 1362152294, the machine's load 5 to 6 on 24 threads.

| | runs | mean tick without / with, ms | less |
|---|---|---|---|
| day 1 | 6 | 11.0 / 8.9, 10.3 / 8.3, 10.9 / 9.1, 11.0 / 9.3, 10.5 / 8.8, 11.1 / 9.0 | 1.6 to 2.1 ms, 15 to 20 in 100 |
| day 5 | 1 | 8.6 / 7.2 | 16 in 100 |
| day 9 | 1 | 3.4 / 3.1 | 11 in 100 |

The middle tick of day 1 is 1.2 to 2.0 ms less. **The machine ran slower than when the work was first timed** (7.1 to 7.4 ms without plans), so the share is what to compare, not the ms. The first form saved 10 to 14 in 100 then. **Nothing here was timed on a phone.**

**Another city saves about half that share.** The review of the change measured the same probe on a walk of its own (she goes from walker to walker), 1,600 ticks, load 5 to 6:

| city, day | runs | mean tick without / with, ms | less |
|---|---|---|---|
| 1362152294, day 1 | 3 | 5.81 / 4.84, 6.15 / 5.03, 5.84 / 4.82 | 17, 18, 17 in 100 |
| 771, day 1 | 3 | 8.59 / 7.97, 9.18 / 8.12, 8.69 / 8.03 | 7, 12, 8 in 100 |
| 771, day 9 | 1 | 2.76 / 2.57 | 7 in 100 |

All of it on one PC.

**Where a tick of the walkers nobody sees goes now**, day 1, each step timed by itself (mode `each`, the clock's own cost in it):

| | a tick | us each |
|---|---|---|
| on a plan, nobody asked | 132.8 | 5.1 |
| on a plan, the curb or a figure asked | 26.8 | 36 |
| a whole step with a plan laid after it: he comes to the next tile | 10.1 | 110 |
| a whole step with none laid after it | 10.3 | 67 |

## Nobody moves otherwise

- **Against `main` (75d5c7ed6)**, every agent's place, speed and heading, digested every 100 ticks over the whole replay of 2,150: the same on days 1, 3, 5, 9, 13 and 14 of the cities 1362152294 and 4242, and on day 3 of both once more with a fire truck called to her street, which drives through the crowd and parks by tick 200. She bumps into somebody nine times on day 1.
- **`tests/test_crowd_plans_unchanged.gd`** steps one crowd with plans and one without on days 1 and 9 of two cities and compares every agent on every tick, and the picture of whoever is seen, with 65 in 100 of the unseen walkers' ticks on a plan at the least. It checks that these have happened to a walker nobody sees: the box leaving one who rests at a curb, figures that walk, stand, are set down and come new, a vehicle as long as the fire truck, a body put on the street and taken away, somebody coming into view off a plan. It catches only what its runs meet: a car that comes to stand before a walker on the road is rare off the screen, and with that ender taken out the suite stays green. A row in `tests/test_lane_mover.gd` holds it.
- **The pictures of day 1** (mode `picture`): of 39,264 ticks of walkers on the screen none faces another way or walks where he should stand, with plans and without.

## What was built otherwise than the plan said

- **The quiet ticks.** As first designed, the curb was asked on every planned tick; one cost 11.6 us and the whole saved 0.4 ms of 7. So the curb also says for how many ticks it would only count down, and the crowd moves him through those in one call (`LaneMover.goes_on_quietly()`). The curb decides as before and no count is longer. Together with the first form it came to 0.75 to 1.0 ms, under the plan's own line of 1 ms and 6 us; the orchestrating session took it in with what it saves.
- **A plan runs to the edge itself.** The plan had it end one tick sooner for safety. Counted by reason, 22.8 unseen walkers a tick took a whole step and got no plan after it, and 9.6 of them stood one step from the edge of their tile. A plan now ends a hair short of the edge, by more than its sums can be off, and the tick that crosses is still a whole one.
- **Whoever has just turned round has a plan too**, 6.4 more a tick: the stride he owes is a clock that runs down on a plan as off it.
- **A figure under way counts as standing where it is.** One that stops on the next tick has not changed by the tick after, so nobody is told of it, and he would walk into it.

## Left

- **The 10.3 whole steps with no plan laid after them**: 3.6 step aside for somebody, 2.6 steer back to their line, 1.4 hurry or wait, 1.3 are held at a body, and the rest is spread over six reasons. Each would need a promise about something that moves. On day 9, 4.0 of 6.6 have a checkpoint's hut on their mind.
- **The 10.1 that come to the next tile** are the design's step 2.
- **The 26.8 asked on a plan** are most of them the curb worked out in full every sixth tick, for somebody near a road or on it. A longer count is refused by the plan, since somebody who hurries would come to the road before it is out.
- **A picture that is known to be out of view for a while** is not used: the drawn box is asked on every tick, since a cut of the view can move it anywhere.
