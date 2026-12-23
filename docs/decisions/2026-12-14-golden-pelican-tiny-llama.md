# golden-pelican — The crowd's cars at their real size · 2026-12-23

Step H of golden-pelican's plan, pull request #2713. The player: "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten).

**Built.**
- **One table of a vehicle's size** (`VehicleFootprint`): the crowd's car and the taxi are 88.5 long, 46.4 wide and 34.6 high on the ground, the body without the mirrors. Strike, caret, horn, the gap in a queue, the stop line, the room past a junction, the ground of a turn and the pop-in margin read it. An event's vehicle answers from the shape its row declares until its own step.
- **The pictures** at that size, with wheels and shadows; the 21 old drawings are gone.
- **A crowd car's nose stands 8 px before its line.** It stood 34 short, a number that was half the old car and 8 and was counted from the nose. The events' cars keep the 34.
- **A car keeps over for her at the curb** (`LaneBerth`): a car this wide is under 9 px from the curb on its lane's line, touched her at the very edge, and so waited there for good. It moves toward the middle inside its lane, by up to 7.6 px on a street running up and 8.1 on one across, only while it drives, and goes past at 30 px/s.

- **Cars weigh the main road less than people do** (`CrowdLanes.ARTERIAL_CAR_BUSYNESS` 4.0, people keep 5.0). At one weight for both, the longer cars filled it: 12.7 of the day's 34 stood or drove on it where 11.0 had, and the share of the time she could set out over it fell from 0.196 to 0.143. Fewer cars a day was not taken: it would have thinned the side streets too, which had lost nothing.

**The traffic beside main**, the same cities with main's cars and with these, two minutes watched on each road (`tests/probes/golden_pelican_traffic_figures.gd`; eight cities on day 2, four on days 5 and 9). Each pair is main, then now: the share of the time she could set out over the road and be across before a car, and the gaps a minute long enough for it.

| Road | Day 2 | Day 5 | Day 9 |
|---|---|---|---|
| The main road | 0.196, 0.202; 7.2, 8.3 | 0.278, 0.329; 9.4, 11.3 | 0.672, 0.687; 8.8, 8.6 |
| A street up | 0.628, 0.588; 7.8, 8.3 | 0.794, 0.746; 6.0, 7.1 | 0.850, 0.841; 4.5, 4.8 |
| A street across | 0.681, 0.684; 5.8, 6.0 | 0.679, 0.676; 5.9, 6.2 | 0.933, 0.913; 2.3, 2.8 |

Cars drive as fast or a little faster (on the main road on day 2 a mean of 65 px/s for 61) and stand as much or a little less (0.40 of the time for 0.42); no car was ever inside another, and the nearest pair in a lane stood 10 px apart. Her crossing and the horn keep their approved timings.

**The junction table beside main** (`tests/probes/plush_lark_table.gd`, 6,576 cases, the same on both). Where she has the right (ordinary streets, an arm missing, her green) no car struck her on either. In all 27 strikes for main's 22, the excess where she walks in front of cars that have the green or the amber. The ten cells with more were asked again with 96 new cases each: 53 for 43, and as many cars reached her body on both (105, 104). Of the 21 struck only by these cars, main's car ran into her in 18 as well, but its narrow front missed her middle. So it is the car's width and no later braking, and nothing was changed for it. Twelve times a car touched her where she had the right, most as she stood 1 to 4 px behind the curb in mid-block: with the cars coming from 300 px away one is left, her running at a car that brakes. The others were set down by the probe too near her to keep over.

**Open to the player's overturn, the orchestrator's picks.**
- The main road's own weight for cars, above.
- Cars go past her when she stands along the very edge of the curb. With the stroller out over the curb they wait for as long as she stands, as in the film the player called good (inbox #2601 in misty-hare).
- A car keeps over for her anywhere along the curb, away from crosswalks too, and for no walker of the crowd.

**Mended on the way.** A car whose tail had just left the crosswalk counted as gone while her stroller stood beside it.

**Left.** The events' cars still wait for good for her within about a px of the edge: they have one speed and no berth, which step J brings.

Evidence: `docs/evidence/golden-pelican-the-crowds-cars-at-real-size-2026-12-23/`.
