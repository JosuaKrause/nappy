# A car that speeds up warns her in time

**What is wrong:** a horn is counted at the speed the car has at that moment, so a car that is pulling off is nearer her in time than its horn says. Worked out for the slowest car (130 px a second) pulling off 160 px from her, she gets 1.1 s of warning on a road of 64 px, where walking off it fairly asks 1.39 s, and 1.3 s on one of 128 px, where it asks 2.78 s; for the fastest (185) 0.91 and 1.13 s. Found by the review of the horn (pull request #2474), which counts the horn by the road's width; today's game has it on its own roads.

**No horn that starts when the car moves can be early enough for a near one.** It reaches her after 0.73 s from 40 px and 2.28 s from 240. The fair time is first possible from:

| Road | A car speeding up to 130 px a second | To 185 |
|---|---|---|
| 64 px | 125 px | 144 px |
| 96 px | 216 px | 273 px |
| 128 px | 306 px | 401 px |

So it has two halves:
- **From those distances up to the watch**, the horn counts the way a car covers while it speeds up to its own speed (`CAR_ACCELERATE`, 150 px a second each second, in `src/crowd/car_strategy.gd`): one formula for every car, not a longer horn for all.
- **Nearer than that**, the pick to try is that a standing car stays standing while she is on the road in front of it, as an event car does. The other way is a horn before it moves.

**First:** how often either happens to her in a played walk (a queue that starts at a green light, a car that had stopped for somebody), and what already spares her: at a crosswalk a car gives way to her, away from one it does not. A car queueing beside her stays silent, as the record bouncy-tapir says.

**Check:** `tests/test_tuning_fairness.gd` drives a car that pulls off in front of her on roads of 64, 96 and 128 px. From the table's distances up to the watch she has the fair time; nearer, the car does not run her over while she walks off at once. How many horns a walk gains beside main, and how long a queue waits for her. **It goes in before the streets are switched on** (step G), since the wide roads make the gap larger. **crowd-traffic** and **balance** govern the files.
