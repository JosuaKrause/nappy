# quiet-bunny — The sewer crew's repair van and its work site modelled in Blender · 2026-12-14

The item `the-sewer-repair-van-and-its-work-site.md`: one of the three crews of the repair van (the row `repair_van`), a utility crew's van parked on the sidewalk with an open manhole, from day 2. Nothing is in the game. Modelled on 2026-12-14 and again, larger, on 2026-12-21; both on #2316.

**The player's words**, direct quotes. Of the photo of a repair van with a crew at a manhole: "but the manhole security border stretches to the left of the person. redact the face of the person but don't crop the picture since the area around the manhole shows how it looks like" (inbox #2258 in fluffy-finch). Of the first model's worker: "the manhole man size is wrong" (inbox #2330 in pebbly-otter). Of the site partly over the curb: "just place it further in" (inbox #2348 in woolly-elk). Of a parked van: "it needs to read as fully blocked" (inbox #2497 in plush-beaver). On the sizes, of a sheet of every vehicle beside her: "I'm okay with sizes like the mail truck"; "a lot of the other ones look too small"; "I can review all new vehicles -- we don't have to match real world size exactly every time" (inbox #2512 in olive-hawk).

**The yes.** Asked for a yes or no to the van with its site, and then shown it with a row of cones along its street side, on the sidewalk and on the road: "Cones on the road it is. draw one of them tipped over and it's perfect" (inbox #2572). Read as: the van with its site is a yes; the cones on the road, one tipped over, and where the van stands (12 px lower than the middle of the upper sidewalk of a street running across, in the middle on a street running up) are not in this model or its pictures (the assistant's reading).

**Built.** A van's cab with a taller box behind it that a person stands in, 138 pixels long (5.52 m), 75 high to its roof (3.00 m) and 61.6 wide over its mirrors, where half the road is 64; in today's gray-green with the cream stripe. A bay through the box shows the big hose reel on both sides, and the rear stands open on a room with the reel of the suction hose, shelves, a toolbox and boots. Behind it the work site, 58 pixels long and as wide as the van: the barrier of posts and striped bars with room round the hole, the round steel rail, the hole with its brick shaft, the cover and a coil of cable on the ground, three cones, and the worker, as big as the people walking by, only head and shoulders out. Eight directions, each with a long shadow. The van without a crew's things and the site are functions of their own, for the cable and the power crew. Evidence: `docs/evidence/quiet-bunny-sewer-repair-van-real-size-2026-12-21/`.

**What it showed.**
- Van and site are 196 pixels long (7.84 m), and stand wholly on either sidewalk in its middle. By golden-pelican's rule for a junction's corner the pair is offered no tile beside a junction, at either end of a block, on both kinds of street; 8 of a block's 10 tiles are left.
- Facing down the screen, a van hides a site behind it but for the edge of one cone. So there the site stands in front of its nose. That changes golden-pelican's plan, which had it behind the van everywhere, and the plan's lines on the site say so.
- The worker's face is clear of the bars and the rail from behind; from either side a bar or a ring crosses his chin or neck.

**Rejected.**
- The first model, on the row's 48 pixels: too low to stand in, its barrier a pixel from the hole's ring, its rail less than half round, the third cone and the rear lamps hidden from the side, its worker too large for so small a van. It stands at `e335d214ff29deeabb490158e5990558630d72f7` (`refs/pull/2316/head`).
- A site 48 long, whose bars stood at the ring again.
- A cone beside the front of the cab: a sliver of it stuck out from behind the van on the way up.
- The crowd's dark glasses under the brim of the hat, which read as an eyepatch.

**Picks, open to the player's overturn.** The length and height; the site in front of the nose where the van faces down the screen; muted spokes on the wheels, as the crowd's cars have; today's yellow and red for the barrier and not the photo's orange and white; one bar on the barrier, as in the photo, where today's has two; the cover flat on the ground; the door at the rear rolled up; the pipes on the roof; what is in the room; no red mark on the side, which the photo's van has.

**Open.** Whether the row's contact shadows give way to the long shadow, which the row does not cast today (`LookSpec.casting_no_shadow()`), is settled when the pictures go into the game. The badge silhouette (`repair_site.svg`) is not redrawn: the row raises no badge. The worker's going up and down is the entry silver-alpaca's; how deep he stands is one number of the model.

**Not tried.** A run of the game, dusk, a danger mark over it, the cable and the power crew's vans.
