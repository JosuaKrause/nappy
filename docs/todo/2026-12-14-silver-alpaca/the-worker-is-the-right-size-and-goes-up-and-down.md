# The manhole worker goes up and down in the game

**What the player gets:** the worker at the open manhole of the repair van, as big as the people walking by, climbs up out of the hole and back into it, over and over, while the van is there.

**The player's words it rests on:** "the manhole man should go up and down" (inbox #2333 in pebbly-otter); of the clip that shows it, "correct position -- assuming it passes the sneak test (you get hit by a car if you try to sneak past) otherwise looks good" (inbox #2572). Of the cones: "Cones on the road it is. draw one of them tipped over and it's perfect" (inbox #2572).

**Where the van stands:** 12 pixels lower than the middle of the upper sidewalk on a street running across, in the middle on one running up, with a row of cones on the road along its street side. Without the cones a car does not hit whoever sneaks past the van there.

**The sewer crew's pictures are made** (`tools/decisions.sh silver-alpaca`, `docs/evidence/silver-alpaca-the-worker-goes-up-and-down-2026-12-21/`): van and site with nobody in the hole, 24 small pictures of him for each view, where each is laid, and the clock of a round; and the row of cones with its shadow and what it covers of the ground (`cones.json`).

**What is left:**
- **The drawing in the game**, which goes in once the modelled van is there (the entry quiet-bunny, with golden-pelican's step for the parked vehicles). The van's picture is the one with nobody in the hole, and he is a layer of his own under the event, as the busker's arm is (`EventScenery`, which knows two pictures and needs 24, or none while he is gone). Each van draws its pauses from its own seed, and he stops while he is off the screen. The caret stands over him.
- **The cones**, which stand in her way like the van: they are laid on the edge of the road beside the middle of van and site, and solid on the ground they cover, so that she goes round them on the road.
- **A wide vehicle on a street running up**: the box of one as wide as the mail truck is 4.8 pixels from the curb, and the cones reach 8. It has to keep clear of them, or be seen to brush them.
- **The van on the lower sidewalk of a street running across**: where it stands is not decided, and it hides most of its cones from the viewer.
- **His shadow**: the van's long shadow has the still worker's in it. Whether it stays as it is, or is one with nobody in the hole while he is gone, is decided at the build.
- **The cable and the power crew** of the same row, which are not modelled yet. The hose of the sewer van is in the small pictures, so each crew gets its own, rendered by the same script.

**What stays:** the row's silence, the barrier and the cones of the site, the van's look. He is a drawing and closes nothing.

**What is judged:** by the player, in the game: that he is seen to work, that he does not draw the eye like a danger (**cues**), and that whoever sneaks past on the side of the road is hit by a car.
