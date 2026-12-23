# lilac-lemur — The larger fire truck has the real one's lamps · 2026-12-23

The last of the entry lilac-lemur, pull request #2710. Nothing is in the game: this truck is in no day yet.

**The player's words**: "so firetruck has also two alternating red lights above the regular forward facing lights. on the top there are four lights on each side diagonally and two in the middle (we can simplify this, too). the four ones on the side are red white red white with white in the innermost. the two in the middle are red. the middle ones just alternate while the outer 8 (1 2 3 4 m m 5 6 7 8) follow 5>7>4>2>6>8>3>1>5", and "at the back of a fire truck there are rear light pairs on each side with red (outer) blue (inner) just alternating on both sides" (inbox #2681 in fluffy-chipmunk). Of a clip that had these lamps on the small drawn truck: "why is the fire truck modeled on the old model?" (inbox #2698 in spry-marten).

**Built.** The model `fire_truck.py` has, in place of its plain red block, a row of lamps at an angle on each front corner of the cab's roof, two red ones between them, two red ones over the headlights, and on each rear corner a red one with a blue one inside it. A corner has four, as the player described the real truck, or two (`SIDE_LAMPS`); the truck's own pictures have four. Each shining lamp is a small picture laid over the truck. Evidence: `docs/evidence/lilac-lemur-the-larger-trucks-lamps-2026-12-23/`, with the clips of both beside each other.

**How they flash in the clips.** The row one lamp after the other, a tenth of a second each, in the player's order, so each comes on 1.25 times a second; with two on a side in the order 3, 2, 4, 1, 2.5 times. A lamp glows for two turns after its own, at 40 and 15 in 100. The three pairs by turns, 0.3 seconds each.

**Open.** Four on each side or two: the player picks from the clips (the review item lilac-lemur-speckled-lark, which says what two would take). Four is built, on the assistant's pick: it is what the player described, and at the size in the game the four can still be told apart. It replaces the earlier pick, two on each side for a simpler truck, which was made before there were pictures of the four.

**Rejected.**
- A render for each lamp, which would have taken hours: two renders have every lamp shine once, with no two neighbors in one, and each pixel is given to the nearest lamp.
- A quarter of a second for the pairs, as on the truck in the game: the pictures of the clip would have lasted unequally long, and the player said of an earlier clip that "the video is stuttering" (inbox #2698 in spry-marten).

**Picks, open to the player's overturn.** The speeds; the short glow and not the long fade of the police car; the numbers counted from left to right as one looks at the truck's front; both sides of the back in step; dark glass in the color a lamp shines in at the back, and clear for the white ones.

**Left for the install** (the entry brisk-toad, the vehicles of the events). The lamps are still to be laid over the truck, from the 106 pictures of the evidence folder. `VehicleLamps`, which says which of a vehicle's lamps shine, has the row of the small drawn truck, two on a side at an eighth of a second, and its pairs at a quarter: this truck needs a row and speeds of its own there.
