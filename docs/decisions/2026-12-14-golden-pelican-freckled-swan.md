# golden-pelican — A car that speeds up warns her in time · 2026-12-20

golden-pelican's item a-car-that-speeds-up-warns-her-in-time, pull request #2479. The horn was counted at the speed a car had at that moment, so a car pulling off near her was nearer her in time than its horn said: the slowest car pulling off 160 px from her gave 1.1 s where walking off a road of 64 px fairly asks 1.39. Found by the review of the horn (pull request #2474, the record bouncy-tapir).

## Measured on main first

Four crowds walked eight ways for a minute each on today's streets (`tests/probes/golden_pelican_pull_off_walks.gd`): a car pulled off at her, with her in its path (as near its line as its strike reaches), nearer than a fair horn reaches 12 times. They came where a light turns green with her on the main road's crosswalk in front of the first car. None came mid-block: an ordinary street's crosswalk spares her already, since its car gives way. Counted over the horn's wider band, as the first count was, it was 31 times, the rest cars pulling off beside her as she walked down a road's middle line, which cannot strike her.

## What was built

- **Whether a car reaches her is asked of the way it will drive** (`CarStrategy._way_to()`): how far it goes before a box in front of it, from its centre the strike's 26 px forward, first covers her, or never. Straight on for a car on no turn, worked out as within the box's half width of its line (`CarStrike.straight_on_until()`, which `tests/test_car_strike.gd` holds to the box asked every quarter px along a straight way); for a car committed to a turn or a turn round, its straight run-up, then the rest of its arc asked at each px and the line of the lane it lands in (`CarTurn.covered_after()`), its arc already begun included. It is asked at two widths: the strike's 14 px for whether it stands for her, and the horn's band of 28 px (`CarStrategy.HORN_HALF_WIDTH`) for whether and when it sounds. On a straight run main's horn is unchanged; on a turn the horn follows the arc.
- **The horn counts the way a car covers while it speeds up** to its lane's speed (`CAR_ACCELERATE`, 150 px a second each second): one formula for every car (`CarStrategy.travel_speeding_up()`). A car at its own speed gets no longer horn.
- **Nearer than that, a standing car whose strike's way covers her stays standing.** One still rolling at a speed that can strike is held at the speed it has. **It sounds its horn once it has stood a horn's length for her, and drives off after two horns** (`CarStrategy.STANDS_FOR_HER_HORNS`; 1.6 s each on a road of 64 px), so it holds no queue for good. Time something else holds it (a light, the car in front) is not counted. A car whose strike's way does not cover her drives past her or turns away from her; one passing beside her still sounds its horn's band as it goes.
- **A car queueing beside her stays silent**: a slow car times its horn from its middle, as on main, and counts a stand toward a horn only while she alone holds it.
- `Crowd._horn()` hands every car in the horn's watch her offset, ahead or behind and either side (`LaneStrategy.find_her_ahead()`, a command, in the shape of the crowd's other findings), then asks whether it sounds its horn (`LaneStrategy.sounds_its_horn_at()`).

## Three reviews, three stand-ins, one question

The three reviews that counted (6433499870, 6433868879, 6434078919) found one kind of defect three times: "is she in this car's way" answered by a stand-in for the way.

1. **The horn's band of 28 px for the stand.** Cars stood for her when their strike could not reach her. Fixed by standing only within the strike's 14 px of the line.
2. **The strike's 14 px of the straight line, for a car about to turn.** A car handed a turn round 10 px ahead, with her 40, 60 or 90 px in front of its nose, stood 3.2 s for her and turned away. The rule the second review gave, her within the straight run-up (`ahead - nose <= turn_run_up()`), was tried and rejected: with her 4 px past where a turn round begins, the arc's first moments still carry the strike over her, and on all three roads the car drove off without standing and struck her 0.43 s later with no horn. The fix was the run-up, then whether the arc leaves her behind (`CarTurn.leaves_behind()`).
3. **That fix still read "in its path" off the straight line.** With her 18 or 24 px beside its line on the side a turn round swings to, 0 or 10 px from its nose, the car did not stand and struck her 0.4 to 0.9 s after its horn.

The orchestrator's rethink on the pull request replaced every stand-in with the one question above, and `leaves_behind()` went into it. Built first with the horn on the strike's 14 px as well, the walks measured horns 504 → 324 (down the main road 105 → 2, down a street 60 → 1, where she walks 16 px from each lane's line); and of the 8 strikes inside the walks' window, all of her stepping into a moving car's lane, six had less horn than on main, five by about 0.13 s and one none at all where main gave 0.13 s. The orchestrator read that as narrowing the warning the item exists to widen: the rethink meant one question of the way, not one width. So the way is asked at the horn's band for the horn and at the strike's width for the stand.

**The table of cases** (`tests/way_table_rig.gd`, one suite a road: `test_tuning_fairness_table_64.gd`, `_96.gd`, `_128.gd`): a car standing in either lane of roads of 64, 96 and 128 px, let go straight on, with a turn round 10 or 70 px on, already in its arc, or into the side street ahead, with her 0, 10, 40, 60 or 90 px from its nose and 0, 10, 14, 15, 18, 24 or 28 px either side of its line: 1950 cases. 598 strike her, each after a horn at least the time to walk the road; 1316 are clear of her, each driving off within 0.3 s with no horn while it stands, and each straight one on the road sounds its horn's band as it passes, with her 40 px or more ahead not before it is fast enough to strike. 36 are touched, the box passing within 0.9 px of her between two ticks, mostly where an arc turns its corner away, and neither answer is asked: 10 stand and sound, where the swept way covers her (her 14 px to the kerb's side, 10 px in front of a turn round 10 px on, among them), and 26 drive off at once and pass her with the band's horn sounding as they move (her 15 px beside a turn round 70 px on, or 14 px beside a turn into a side street, among them); the two lanes of a road answer some of them differently. The fourth review moved each touched case a third and two thirds of a px along and across (720 runs): 52 struck, each after at least the fair horn. One suite a road, since the table as one suite took 270 s, past the longest suite CI's shards plan around.

| Over four crowds, main → here | |
|---|---|
| horns | 504 → 519, a car fast enough to strike speeding up past her in the horn's band sounding a little earlier |
| strikes | 20 → 20, and the eight in the walks' window the same cars on the same ticks with the same horn before each (0.03 to 0.93 s, all her stepping into a moving car's lane) |
| pull-offs at her in its path inside a fair horn | 12 → 5, the five after two horns, in the walk that stands six seconds in the main road's lane |
| car-seconds standing with her in its path | 298 → 359; the longest stand 6.3 s on both |
| car-seconds of slow cars in a junction box | 751 → 828, all 77 of it in the walk that stands in the main road's lane; the seven other walks the same on both |

On day 1, with her on the main road's crosswalk in front of the first car at a red light (`recipe.json` in the evidence): on main the car pulls off at the green, sounds its horn 0.75 s before it reaches her; here it stands, sounds its horn 1.5 s after the green and reaches her 2.75 s after the horn.

The crowd's tick: the least mean over eight alternating rounds is within 0.84% of main's either way, under the rounds' own spread of 1.3 to 3%; day 13 on the road is 0.84% on its least and 0.82% on its median, so a sweep cost of that size there is not ruled out.

## Chosen, open to the player's overturn

- **The hold, and the patience of two horns.** The other way, a horn before a standing car moves, would need a car to know she is about to be in front of it. A longer horn for every car was not taken.
- **A queue on the main road waits for her up to about 3.2 s**, and a queue held for her can back up through the junction box behind it, where a car drives in behind one still rolling. That is the entry pebbly-gecko (the last car of a queue stops in the junction), which this makes more frequent and does not cause; its fix ends it.

- **A turning car's horn follows its arc**, where main's sounded along its straight line or its arc's tangent at somebody its turn never reached, and missed somebody its arc swings toward. The alternative, main's straight horn on a turn, was not taken: it sounds where the car cannot reach her and is late where it can.
- **The strike's width for the stand, the horn's band for the horn.** The orchestrator's reading of the rethink: a horn on the strike's width alone takes horn lead from the strikes of somebody stepping into a lane, which the item exists to widen.
- **The table's touched cases**, within 0.9 px of the box between two ticks, ask nothing: 10 stand and sound where the swept way covers her for less than a tick's travel, and 26 drive off at once and pass her with the band's horn.
- **A car inching off beside her below 20 px/s is silent, as on main.** A car that slow, speeding up with only its horn's band over her (a queue car inching into a gap), counts its horn from its middle at the speed it has; counted speeding up, it sounded at her where main does not, 522 horns in the walks rather than 519. Where its strike's way covers her it still counts speeding up.

**Seen, not changed:** an event car that drives (`EventCarDriving`) stands for as long as she stays in its lane, with nothing that ends the stand. Its contract is not the crowd's.

## Evidence

`docs/evidence/golden-pelican-a-car-that-pulls-off-2026-12-20/`: the light turning green with her in front of the car, on both, as a burst and a sheet of frames; the walks on both, with each strike's horn; the tick's cost; and the five suites of the contract run with each of thirteen lines taken out (`without-each-line.txt`): without the stand 596 checks fail, the horn while it stands 593, the horn while it speeds up 12, the patience 518, the horn at its own speed 9, the way of a car committed to a turn 463, the arc 201, the straight beyond the arc 3, the straight run-up 94, the strike's width for the stand (the horn's band instead) 485, the horn's band for the horn (the strike's width instead) 195, the horn's way for a turning car (its band straight on, as on main) 3, and main's silence for a car inching off beside her 117.
