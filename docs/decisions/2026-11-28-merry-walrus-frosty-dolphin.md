# merry-walrus — The crowd's tick is cheaper than before people looked at the cars · 2026-12-24


The player: "it is now very laggy we need to sort that out", "it's also laggy on the laptop" (speckled-elk #1811). The rule that nobody of the crowd is driven through (the record leafy-magpie) had made the crowd's tick dearer, 7 to 17 in a hundred in the middle at the six corners below. The work: take away questions asked for nothing, and change nobody's step.

## Measured

`tests/probes/merry_walrus_crowd_tick.gd`: she goes round a corner over all its crosswalks for 60 s, day 1, the day's events standing, headless, only what is on the screen drawn. The three trees one after another, one run at a time, on a busy desktop (load 5 to 7 on 24 threads). The whole tick in ms: the middle / what 5 / what 1 in a hundred are slower than. *Before the rule* is 5a890e3b3, *with it* 8016c7142.

| City, corner | before the rule | with it | now |
|---|---|---|---|
| 4242, main road | 7.20 / 7.98 / 8.89 | 7.97 / 8.97 / 9.85 | 5.98 / 6.69 / 7.17 |
| 4242, side | 7.53 / 12.66 / 13.81 | 8.49 / 12.81 / 14.61 | 6.57 / 9.21 / 12.59 |
| 4242, far | 7.35 / 8.36 / 8.94 | 8.59 / 9.75 / 10.41 | 6.77 / 7.82 / 9.11 |
| 90210, main road | 7.55 / 8.58 / 9.59 | 8.39 / 13.85 / 15.56 | 6.57 / 7.39 / 7.80 |
| 90210, side | 7.91 / 13.21 / 14.63 | 8.43 / 10.18 / 14.88 | 6.42 / 7.59 / 8.22 |
| 90210, far | 7.40 / 12.65 / 13.69 | 7.99 / 9.50 / 14.33 | 6.18 / 7.15 / 7.82 |

The slowest ticks move with what else the machine does, so those over 12 ms are no figure of the tree.

**Where it went**, the middle of each part at the same corners, with the rule / now: the walkers' steps 4.9 to 5.2 / 3.4 to 3.7; the cars' steps 1.2 / 1.0; the cars asked of her 0.3 to 0.9 / the same; the junctions 0.41 to 0.45 / 0.35 to 0.39; the cars asked of the people on a road 0.28 to 0.36 / 0.23 to 0.30; the queue 0.24 to 0.28 / 0.14 to 0.16; her own half 0.15, what is refreshed 0.11, the doors 0.01. **Two thirds of the tick was the walkers' steps long before the rule**, which itself added 0.3 for the people on a road and 0.2 to 0.5 at the curbs.

## Taken away

The first four together, then the last two, by the engine's own count of time in each function (which makes small functions look dearer than they are), µs a tick before / after:

- **Whether somebody has left the crowd's box** (601 / 217): one look at a rectangle answers for nearly everybody (`CrowdField.is_well_inside()`).
- **The picture of somebody off the screen** (853 for all walkers; the end of an agent's tick 2236 / 1148): only the way he faces and his standing are kept, and the sector is worked out when the heading changes (`AgentLook.goes_unseen()`).
- **The lanes a walker looks down for a body** (477 / under 100): `ClearGround` had the answer of each tile already.
- **The lists of cars and walkers** (194 / a few): sorted when somebody has come or gone, which comparing the crowd with who was last sorted tells; where the crowd takes a body out itself it forgets who that was, since a car parked and let in again on the next tick leaves the crowd reading as it did.
- **Which junction a car or a walker comes to** (323 / under 50): kept for as long as he is on the same tile.
- **Small calls on the way of every walker** (a car's arc asked of somebody with no turn, the figures near him where there are none).

**With the power out**, on a busier machine (load 8 to 10), the middle before the rule / with it / now: day 1 of city 90210, two rounds, 8.1 to 12.2 / 9.8 to 11.0 / 7.3 to 8.5; day 14 of both cities 4.2 to 5.3 / 4.3 to 5.3 / 3.5 to 4.7. One earlier round of day 1 there read 10.0 to 11.6 for now, every part of the tick dearer alike, what is refreshed at its start included, which this work does not touch: the machine, so it was run again.

**On day 9**, by day, 120 s a corner, load 8 to 9: 2.6 to 2.8 with the rule and 2.2 to 2.5 now.

**The same play.** Everybody's place and speed, tick by tick, are the same with the rule as it was and now, at every corner run: both cities, three corners each, 60 s a corner on day 1 by day and with the power out and on day 14 with it out, and 120 s on day 9, whose crowd queues at huts and gates. So nobody is driven through who was not, and no wait is another.

## A turn that is no turn

"Vector2 cannot be normalized, the elements must be finite", four times in a run of CI: the half turn in the street, laid for a car that stands on the exact middle of its road. Its circle goes round that middle, so it had no radius, and every place on it was no number. Such a turn is refused before its ground is looked at (`CarTurn.has_a_circle()`); the car steers on toward its lane and asks again. That the car stood there is read off the turn's own sums, since that is the one case with no radius; the car of that run was not looked up.

## Left

- The cars asked of her (`WayPastHer`) are the dearest thing beside the steps, 0.3 to 0.9 ms, and were before the rule. Not touched: it is what keeps her from being struck.
- Told of every change instead of comparing: the lists of cars and walkers stay right for a suite that adds somebody to the crowd directly.
- No windowed frame was taken; the figures are of the tick alone.
