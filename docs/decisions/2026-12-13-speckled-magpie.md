# speckled-magpie — One pedestrian modelled in Blender, with two walks, and shadows from the models · 2026-12-13

The whole entry "A pedestrian modelled in Blender, with a proper walking animation" (inbox #2193 in lilac-ibis). Shown the figure from every side, the player said, direct quote: "The pedestrian looks good from all sides" (issue #2209). The hair was shortened and the glasses drawn round and dark after that. Nothing of it is in the game: teal-osprey puts the pedestrians there, coral-hedgehog the shadows.

**Built.** A script models one pedestrian on a skeleton and renders the game's five views in eight pictures a cycle, the coat apart from the trim. Two tables of joint angles drive it: one posed by hand, one measured from the clip `Walk_Loop` of the Universal Animation Library by Quaternius (CC0; only its numbers are kept). A second script presses the pedestrian and the Blender car flat along the light for their shadows. All of it, with the commands, is in `docs/evidence/speckled-magpie-blender-walker-2026-12-13/`.

**What the player chose.** Today's art style on better models (inbox #2201 in bouncy-hedgehog); both walks kept and one drawn at random for a pedestrian, the library's lifting its legs less (inbox #2197 and #2204 in bouncy-hedgehog); the long shadow first, at the buildings' angle (inbox #2205 in sandy-gecko). Eight pictures a cycle was the session's suggestion, which they agreed to (inbox #2195 in sandy-yak).

**What it showed.**
- A standing foot keeps its spot only if a cycle covers 34.9 px going east, 26.7 on a diagonal and 22.4 going north or south, since the game's ground is drawn flat and the camera looks down 40 degrees.
- Between two pictures the body glides, so the foot drifts up to 2.2 px with eight pictures, 2.9 with six and 4.4 with four.
- What sits on the near side of the head lands low in the picture: an eye at its usual height reads as a mouth on the front diagonals.
- Both walks cost 160 pictures and 174,720 px at the game's scale, against 20 and 13,680 today; the long shadow for both costs 128 pictures and 159,744 px.
- From the front and the back the two walks hardly differ once the library's leg is lowered; from the side and the diagonals they do.

**Tried and not kept.**
- The clip's own thigh lift of 46 degrees, where 28 is built: the knee came through the coat.
- Blender's line tool for the outline: stray strokes where bending parts meet.
- The Blender car's four steps of shading, where two are built: too far from today's drawing.
- Clear glasses: they blur into the skin at the game's size.

**The picks, each open to the player's overturn.**
- A pedestrian steps about one and a half times as often going north and south as going east. The plainer alternative is today's one rate, with the foot sliding about 6 px a step.
- The body glides between two pictures. The plainer alternative is moving it only when the picture changes, in small jumps.
- The canvas is 26 by 42, where today's is 18 by 38, which the stride does not fit.

**What the game still needs:** a standing picture with both feet down (PLAYTEST-65), shadows for the walk posed by hand, and the stride advanced by the ground as the camera sees it.
