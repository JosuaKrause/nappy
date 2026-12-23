# golden-pelican — The crowd's cars at their real size · 2026-12-23

Step H of golden-pelican's plan, pull request #2713. The player: "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten).

**Built.**
- **One table of a vehicle's size** (`VehicleFootprint`): the crowd's car and the taxi are 88.5 long, 46.4 wide and 34.6 high on the ground, the body without the mirrors. Strike, caret, horn, the gap in a queue, the stop line, the room past a junction, the ground of a turn and the pop-in margin read it. An event's vehicle answers from the shape its row declares until its own step.
- **The pictures** at that size, with wheels and shadows; the 21 old drawings are gone.
- **A crowd car's nose stands 8 px before its line.** It stood 34 short, a number that was half the old car and 8 and was counted from the nose. The events' cars keep the 34.
- **A car keeps over for her at the curb** (`LaneBerth`): a car this wide is under 9 px from the curb on its lane's line, touched her at the very edge, and so waited there for good. It moves toward the middle inside its lane, by up to 7.6 px on a street running up and 8.1 on one across, only while it drives, and goes past at 30 px/s.

**Open to the player's overturn, the orchestrator's picks.**
- Cars go past her when she stands along the very edge of the curb. With the stroller out over the curb they wait for as long as she stands, as in the film the player called good (inbox #2601 in misty-hare).
- A car keeps over for her anywhere along the curb, away from crosswalks too, and for no walker of the crowd.

**Mended on the way.** A car whose tail had just left the crosswalk counted as gone while her stroller stood beside it.

**Left.** The events' cars still wait for good for her within about a px of the edge: they have one speed and no berth, which step J brings.

Evidence: `docs/evidence/golden-pelican-the-crowds-cars-at-real-size-2026-12-23/`.
