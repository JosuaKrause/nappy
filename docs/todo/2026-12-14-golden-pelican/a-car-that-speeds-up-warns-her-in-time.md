# A car that speeds up warns her in time

**What is wrong:** a horn is counted at the speed the car has at that moment, so a car that is pulling off is nearer her in time than its horn says. Worked out for a car that pulls off 160 px from her, she gets 1.1 s of warning on a road of 64 px, where walking off it fairly asks 1.39 s, and 1.3 s on one of 128 px, where it asks 2.78 s. Found by the review of the horn (pull request #2474), which counts the horn by the road's width; today's game has it on its own roads.

**First:** how often it happens to her in a played walk (a queue that starts at a green light, a car that had stopped for somebody), and whether what it does next already spares her: a car gives way to her where it can still stop. **The pick to try:** the horn counts the way a car covers while it speeds up to its own speed (`Tuning` holds the rate), one formula for every car, not a longer horn for all. A car queueing beside her stays silent, as the record bouncy-tapir says.

**Check:** `tests/test_tuning_fairness.gd` drives a car that pulls off at 40 to 240 px from her on roads of 64, 96 and 128 px, and she has the fair time or the car stops; how many horns a walk gains beside main. **It goes in before the streets are switched on** (step G), since the wide roads make the gap larger. **crowd-traffic** and **balance** govern the files.
