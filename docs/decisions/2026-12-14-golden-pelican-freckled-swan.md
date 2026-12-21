# golden-pelican — A car that speeds up warns her in time · 2026-12-20

golden-pelican's item a-car-that-speeds-up-warns-her-in-time, pull request #2479. The horn was counted at the speed a car had at that moment, so a car pulling off near her was nearer her in time than its horn said: the slowest car pulling off 160 px from her gave 1.1 s where walking off a road of 64 px fairly asks 1.39. Found by the review of the horn (pull request #2474, the record bouncy-tapir).

## Measured on main first

Four crowds walked eight ways for a minute each on today's streets (`tests/probes/golden_pelican_pull_off_walks.gd`): a car pulled off at her nearer than a fair horn reaches 31 times. They came where a light turns green with her on the main road's crosswalk in front of the first car, and where a queue pulls off with her walking down its lane. None came mid-block: an ordinary street's crosswalk spares her already, since its car gives way (454 stands there, every one ended by her leaving).

## What was built

- **The horn counts the way a car covers while it speeds up** to its lane's speed (`CAR_ACCELERATE`, 150 px a second each second), from its nose: one formula for every car (`CarStrategy.travel_speeding_up()`). A car at its own speed gets no longer horn.
- **Nearer than that, a standing car stays standing while she is on the road in front of it**; one still rolling at a speed that can strike is held at the speed it has. **It sounds its horn once it has stood a horn's length for her, and drives off after two horns** (1.6 s each on a road of 64 px), so it holds no queue for good, and she can cross in front of it without a horn. Time something else holds it (a light, the car in front) is not counted.
- **A car queueing beside her stays silent**: a slow car times its horn from its middle, as before, and counts a stand toward a horn only while she alone holds it.
- `Crowd._horn()` keeps the geometry and asks the car (`LaneStrategy.finds_her_ahead()`).

| Over four crowds, main → here | |
|---|---|
| horns | 504 → 496 |
| strikes | 20 → 20 |
| pull-offs at her inside a fair horn | 31 → 5, the five after two horns, in the walk that stands six seconds in the main road's lane |
| car-seconds standing for her | 439 → 514; the longest stand 6.5 s on both |
| car-seconds of slow cars in a junction box | 751 → 844, 77 of it in the walk that stands in the main road's lane |

The crowd's tick is within 0.3% of main's either way, inside the runs' own spread.

## Chosen, open to the player's overturn

- **The hold, and the patience of two horns.** The other way, a horn before a standing car moves, would need a car to know she is about to be in front of it. A longer horn for every car was not taken.
- **A queue on the main road waits for her up to about 3.2 s**, and a queue held for her can back up through the junction box behind it, where a car drives in behind one still rolling. That is the entry pebbly-gecko (the last car of a queue stops in the junction), which this makes more frequent and does not cause; its fix ends it.

**Seen, not changed:** an event car that drives (`EventCarDriving`) stands for as long as she stays in its lane, with nothing that ends the stand. Its contract is not the crowd's.

## Evidence

`docs/evidence/golden-pelican-a-car-that-pulls-off-2026-12-20/`: the walks on both, the tick's cost, and each new line seen failing without it (12, 15, 12 and 24 checks).
