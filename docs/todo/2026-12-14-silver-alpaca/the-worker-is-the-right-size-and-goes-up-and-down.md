# The manhole worker goes up and down in the game

**What the player gets:** the worker at the open manhole of the repair van, as big as the people walking by, climbs up out of the hole and back into it, over and over, while the van is there.

**The player's words it rests on:** "the manhole man should go up and down" (inbox #2333 in pebbly-otter); of the clip that shows it, "correct position -- assuming it passes the sneak test (you get hit by a car if you try to sneak past) otherwise looks good" (inbox #2572). The sneak test is about where the van stands, and is passed by the note on inbox #2572 at 14 pixels lower than the middle of the upper sidewalk of a street running across, and 9 pixels closer to the road than the middle on a street running up.

**The sewer crew's pictures are made** (`tools/decisions.sh silver-alpaca`, `docs/evidence/silver-alpaca-the-worker-goes-up-and-down-2026-12-21/`): van and site with nobody in the hole, 24 small pictures of him for each view, where each is laid, and the clock of a round.

**What is left:**
- **The drawing in the game**, which goes in once the modelled van is there (the entry quiet-bunny, with golden-pelican's step for the parked vehicles). The van's picture is the one with nobody in the hole, and he is a layer of his own under the event, as the busker's arm is (`EventScenery`, which knows two pictures and needs 24, or none while he is gone). Each van draws its pauses from its own seed, and he stops while he is off the screen. The caret stands over him.
- **His shadow**: the van's long shadow has the still worker's in it. Whether it stays as it is, or is one with nobody in the hole while he is gone, is decided at the build.
- **The cable and the power crew** of the same row, which are not modelled yet. The hose of the sewer van is in the small pictures, so each crew gets its own, rendered by the same script.

**What stays:** the row's solidity, its size on the ground, its silence, the barrier and the cones, the van's look. He is a drawing and closes nothing.

**What is judged:** by the player, in the game: that he is seen to work, and that he does not draw the eye like a danger (**cues**).
