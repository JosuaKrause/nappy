# golden-pelican — The horn is timed from the car's nose, by the width of the road she stands on · 2026-12-20

Step F of the plan (`docs/todo/2026-12-14-golden-pelican/plan.md`, sections 3.3 and 3.6, with the widths of curly-marmot's). The player's streets have roads of 96 and 128 px, and a horn of one length for every road would be too short to walk off the wide one.

## What was built

Every horn is counted to the car's nose and lasts as long as the road under her asks, the wider of the two in a junction box (`Tuning.car_horn_time()`): 1.6 s on 64 px, 2.2 on 96, 2.9 on 128, where the least that is fair is 1.39, 2.09 and 2.78. The watch follows from the map's widest road. The amber is worked out from the slowest car's last stopping distance, the box and the front half of the car (`Tuning.signal_amber_seconds()`): 2.0 s today, 2.4 on the player's streets.

**On today's streets one thing changes:** a car's horn starts 26 px of its travel earlier, about 0.2 s. Over two crowds and three walks of a minute each, every walker and car stood where it stands on main on every tick and she was struck as often; what the crowd charges her rises by at most 7%, down the middle of a road for the whole minute.

## Chosen where the plan is silent, open to overturn

- **The spare over the fair time is 0.11 s, rounded up to the next tenth.** The plan gives the times and no rule; with 0.10 a road of 64 px would get 1.5 s.
- **A car too slow to run anybody over counts from its middle.** Counted from the nose, a car stopping in a queue beside her sounded at every stop.
- `CAR_BRAKE` stands in `Tuning`, its value the same, since the amber is worked out from it.

## Left to the steps after it

- **The amber clears the main road's cars only**, as the plan has it. On the player's streets a side street's car crosses 288 px and by the same sum asks 2.6 s, so 2.8. Such a car gives way to her at its own crosswalk past the box: driven on roads of 64, 96 and 128 px it stopped for her each time she waited at the curb, and was past each time she walked up at the main road's green. What is left is a car too close to stop when she steps out, and step G judges it.
- **A car that is speeding up warns her for less than is fair**, on main as well, since the horn is counted at the speed it has at that moment; the wide roads make it worse. It is golden-pelican's item a-car-that-speeds-up-warns-her-in-time, before step G.
- The crowd's cars in the fairness suite run on the two widths in tiles of 32 px, since the crowd refuses an uneven tile until curly-marmot's step W2.

## Evidence

`docs/evidence/golden-pelican-horn-by-the-roads-width-2026-12-20/`: one horn on main and here, the walks' table, and each case failing without its line.
