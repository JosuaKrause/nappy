# sandy-quail — She sees as far ahead going up as going down · 2026-12-23

The player, of the street after day 1's turn: "up or down shouldn't really matter, no?" (inbox #2688). Shown a clip of today's picture beside one that reaches further up: "I like it" (inbox #2728 in silver-bunny). With it they asked for more: "in general we can let the camera smoothly move so she can see more ahead of her" (inbox #2728 in silver-bunny). That general lead is not built here: it is the entry crisp-sparrow.

**Why it differed.** A figure is 42 px tall and stands on its feet, so coming down the screen the whole of him is in the picture that much later than coming up it.

**Built.** `Stroller.lead_for()`: her view leads 42 px (`Tuning.CAMERA_LOOK_AHEAD_UP`) further straight up the screen, by the square of how far up she faces, so across and down are as before. The further reach is eased once by itself before the camera's follow takes it, at two fifths of the follow's rate: half of it is there 0.9 s after she turns up and nine tenths after 2.3 s. So it starts from rest at a turn and stops as softly as before. It goes out at the same rate. It holds in the whole game, the escape included.

**How far a thing has to be before it is taken away moves with it.** Turned aside from a walk up, the lead across is out while the further reach is still in, and the view's far corner then gets 423 px from her, past the 420 px that was the distance. `Tuning.OUT_OF_SIGHT` is now derived from the view's half extents, the two leads and the explosion's shake, 10 px past the furthest corner: 442 px in place of 420. The leads and the shake's width are in `Tuning` for it. What it moves: a thing that leaves is taken away 22 px farther off, a car or a walker recycled near her likewise, the raid and the park's cordon keep that much farther off, and the quay's rail is laid that much longer. Day 11's market is chosen by it too: a block whose frontage is nearer her than this distance is passed over when the block to board up is picked, so a block that was far enough at 420 px can be left for now, and another boarded up for the rest of the run, or the same one later. What the dawn and the units place is unchanged, and so is the cost table.

**Seconds from a walker coming straight at her being whole in the picture to reaching her**, both walking, the camera settled:

| her pace | up before | down | up now |
|---|---|---|---|
| 92 px/s | 1.33 | 1.67 | 1.67 |
| 124.2 px/s (1.35 times) | 1.06 | 1.33 | 1.33 |

The picture's edge ahead of her feet, walking, is 249 px going up (207 before), 207 going down and 361 across.

**At the turn**, read off recordings of a walk from along to up: the view sweeps at most 137 px/s against 115 before, and its speed changes by at most 144 px/s within a tenth of a second against 141.

**Placement** knows the longer lead: a street event her walk places is kept out of 42 px more above her, and the distance her view can come while a screen-edge badge is up alone is 106 px in place of 92. Nothing else moves: what bounds her view down the screen is unchanged, so the car put onto the bridge past the map's south edge keeps its distance, and a car at the north portal is under the roof or in the dark wherever the view is.

**Day 1's lesson on a street running up** (run seed 2, the running game with the day's crowd): the thought about the dog walker goes up 0.3 s earlier, and crossing 1.5 s after it takes the bar to 4 points, short of him, where without the further reach it takes it to 17 and she bumps into him. Walking on past him takes it to 25 either way, the bump included. A street running down is untouched.

**Rejected.** The further reach eased in as fast as the rest of the lead: the view swept 160 px/s at the turn. Keeping the distance at 420 px and letting the further reach go faster than it came: at five thirds of the follow's rate the corner stayed within, but a turn away from up swept 170 to 204 px/s, and at once 233, which is not the softness the player judged in the clip. A flag to set the reach by hand, which the trial had: it sets only the reach up the screen, and nothing is left to compare with it. Against the lesson's difference, the choices the player had beside this one: the first walk always down the screen, or leaving it; what was tried on the dog himself is in sandy-quail-brisk-otter.
