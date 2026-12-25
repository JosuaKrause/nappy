# golden-pelican — The crowd's cars at their real size · 2026-12-23

Step H of golden-pelican's plan, pull request #2713. The player: "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten).

**Built.**
- **One table of a vehicle's size** (`VehicleFootprint`): the crowd's car and the taxi are 88.5 long, 46.4 wide and 34.6 high on the ground, the body without the mirrors. Strike, caret, horn, the gap in a queue, the stop line, the room past a junction, the ground of a turn and the pop-in margin read it. An event's vehicle answers from the shape its row declares until its own step.
- **The pictures** at that size, with wheels and shadows; the 21 old drawings are gone.
- **A crowd car's nose stands 8 px before its line.** It stood 34 short, a number that was half the old car and 8 and was counted from the nose. The events' cars keep the 34.
- **A car keeps over for her at the curb** (`LaneBerth`): a car this wide is under 9 px from the curb on its lane's line, touched her at the very edge, and so waited there for good. It moves toward the middle inside its lane, by up to 7.6 px on a street running up and 8.1 on one across, only while it drives, and goes past at 30 px/s.

- **Cars weigh the main road less than people do** (`CrowdLanes.ARTERIAL_CAR_BUSYNESS` 4.0, people keep 5.0). At one weight for both, the longer cars filled it: 12.7 of the day's 34 stood or drove on it where 11.0 had, and the share of the time she could set out over it fell from 0.196 to 0.143. The streets running up pay for it, since the cars the main road no longer draws drive there: the share of the time she can set out over one went from 0.628 to 0.588 on day 2 and from 0.794 to 0.746 on day 5, with more gaps a minute long enough to cross in (7.8 to 8.3, 6.0 to 7.1). The streets running across lost next to nothing. Fewer cars a day was not taken: it would have thinned every street.

**The traffic beside main**, the same cities with main's cars and with these, two minutes watched on each road (`tests/probes/golden_pelican_traffic_figures.gd`; eight cities on day 2, four on days 5 and 9). Each pair is main, then now: the share of the time she could set out over the road and be across before a car, and the gaps a minute long enough for it.

| Road | Day 2 | Day 5 | Day 9 |
|---|---|---|---|
| The main road | 0.196, 0.202; 7.2, 8.3 | 0.278, 0.329; 9.4, 11.3 | 0.672, 0.687; 8.8, 8.6 |
| A street up | 0.628, 0.588; 7.8, 8.3 | 0.794, 0.746; 6.0, 7.1 | 0.850, 0.841; 4.5, 4.8 |
| A street across | 0.681, 0.684; 5.8, 6.0 | 0.679, 0.676; 5.9, 6.2 | 0.933, 0.913; 2.3, 2.8 |

Cars drive as fast or a little faster (on the main road on day 2 a mean of 65 px/s for 61) and stand as much or a little less (0.40 of the time for 0.42); no car was ever inside another, and the nearest pair in a lane stood 10 px apart. Her crossing and the horn keep their approved timings.

**The junction table beside main** (`tests/probes/plush_lark_table.gd`, 6,576 cases, the same on both). Where she has the right (ordinary streets, an arm missing, her green) no car struck her on either. In all 27 strikes for main's 22, the excess where she walks in front of cars that have the green or the amber. The ten cells with more were asked again with 96 new cases each: 53 for 43, and as many cars reached her body on both (105, 104). Of the 21 struck only by these cars, main's car ran into her in 18 as well, but its narrow front missed her middle. So it is the car's width and no later braking, and nothing was changed for it. Twelve times a car touched her where she had the right, most as she stood 1 to 4 px behind the curb in mid-block: with the cars coming from 300 px away one is left, her running at a car that brakes. The others were set down by the probe too near her to keep over.

**The review accepted it** (the first review on #2713): it played 17 cases struck only here tick by tick, and in every one she walks onto the road, against the light or with the power out, in front of a car that drives in her view, 20 to 24 ticks before it reaches her in the five it looked at closest. The horn does not save her there, it comes about 4 ticks before; the painted road and the car in plain view are what keeps it fair. The skill asks since then: where she has the right, no strike ever; elsewhere more than main only where each such case has been played and she walked in front of a car she could see.

**Open to the player's overturn, the orchestrator's picks.**
- The main road's own weight for cars, above.
- Cars go past her when she stands along the very edge of the curb. With the stroller out over the curb they wait for as long as she stands, as in the film the player called good (inbox #2601 in misty-hare).
- A car keeps over for her anywhere along the curb, away from crosswalks too, and for no walker of the crowd.

**The events' vehicles** keep their size, their stop line and their corners. A turn is laid for the vehicle that takes it, handed in: for the crowd's cars their own ground, for the events' the 52 by 28 px their corners were laid for before, whichever row drives. Each row's own drawn shape was not taken for that: they are 42 to 58 px long, so every corner would have moved a little before any of them has its real size. Two rules they share with the crowd's cars did change for them (below).

**Mended on the way, for the events' cars too.** A car whose tail had just left the crosswalk counted as gone while her stroller stood beside it (`HerCrossing.ground_with()`). And standing exactly on the curb's edge counts as the sidewalk, not the road (`CrosswalkWish`).

**A half turn in the street stays between the curbs and never comes over her.** Before a road shut in mid-block, with no junction left to turn in, a car turns round between the two lanes. On the circle between the lanes' lines the real car's corners came up to 6.8 px past both curbs of a street running up, and she was overlapped when she stood along the curb's edge beside it. The player's rule is that no car that drives overlaps her, so:
- It turns on three arcs from lane to lane: over on a wide circle for 30 degrees, round the middle of the road on the widest circle that keeps its corners between the curbs (23.0 px of ground on a street running up, a hair under half the car's width, where the lanes' was 32), and out on a wide one. It takes 63 px of road before the car's middle on a street running up and 76 on one across.
- It does not begin while she stands within about 25 px of the curb beside the turn, and its queue stands behind it for as long. A car that stood for her on its arc does not set off while she touches it.
- Tried first and rejected: the car came over toward the middle before the turn, for which it needs 56 px of road more. Where the day shuts a street running up just past a junction it had not got them, and stood there for good with the street behind it, in 5 of 18 such places on days 11 and 13 (the delta review). Reversing in two parts was not built: the traffic has no reverse gear.
- No car is put down where a road shut close before it leaves it no room to turn round, in the morning or coming in, while there is another place.

**Counted** (`tests/probes/golden_pelican_cars_that_stand.gd`), six cities on days 11 and 13, 192 places where a lane is shut within five tiles past a junction, a minute at each: no car stood longer than 20 seconds with nothing in front of it. At one of the 192 places cars turned their heading round where they stood, 13 times, since the lane back was taken by cars that waited at the junction; in the two of these cities main was watched in, it did so 33 times at 64 places, where these cars did 13 times. Counted with the longer wait below.

**The wait for the lane a half turn lands in stays at the queue's least gap at the pace of a turn**, 1.2 seconds on a street running up and 1.7 on one running across. A longer one, 2.7 and 3.7, was tried for the road the half turn keeps free there and taken back. On the first twelve mornings of a minute each on the streets of `tests/test_crowd_on_the_players_streets.gd` (`tests/probes/golden_pelican_turns_before_a_precinct.gd`) the counts of turns were the same on eleven. A car reversed on two of the first six, and with the longer wait the same car reversed at the same place 1.5 seconds later, so it gained neither a turn on its arc. Those six counted 218 half turns on the arc for 211 and 2 on the spot for 2; the 7 more are the traffic going another way afterwards. On the first morning it was no traffic that refused the car: the car behind it had booked the same landing for its own half turn, and could not drive to it past the car that stood.

**Found with it:** at a junction where the street a car comes by ends, as at the city's edge, the real car's nose came 3 px over the sidewalk ahead in the turn over the far lane, so that turn was refused and the car turned round over the sidewalk instead. It ends that turn nearer the middle of the road it joins now, and no turn is let over a curb any more.

**Beside the people who wait at red** (mossy-goose, pull request #2719): the gap one of them crosses in on red is worked out from the real car's length and width (`GapInTheTraffic`). Three cities, two crossings each, days 1 and 4: 236 people went over on red and no car met one, and somebody stood at the curb in 59 of 60 reds.

**What it costs**, three recorded walks each of 25 seconds in turn with main's cars, the machine at a load of 6 to 7 on 24 cores: the crowd's tick 9.1 to 9.4 ms in the middle for main's 8.7 to 9.2, half the frames under 22.4 to 23.7 ms for 21.9 to 24.2, and the day's first frame 179 to 185 ms for 153 to 168.

**Left.** In mid-block, away from a crosswalk, a car that drives straight past her does not wait for a stroller held out over the road: as far over as its lane lets it be it still passes over the stroller's front, by about 2 px on a street running up and 3 on one running across. That belongs to the rule that no car that drives overlaps her (pull request #2640).

**Left.** The events' cars still wait for good for her within about a px of the edge: they have one speed and no berth, which step J brings.

Evidence: `docs/evidence/golden-pelican-the-crowds-cars-at-real-size-2026-12-23/`.
