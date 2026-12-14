# golden-magpie — The mother and her stroller, modelled in Blender and shown beside today's · 2026-12-14

The entry's first item, pull request #2208: a trial. Nothing is in the game; today's pictures stay there until the new ones are approved in their place.

**Built.** A script models the mother on a skeleton, after today's illustrated one in posture, proportions, coat and haircut, and one solid stroller with her hands on its bar. Both stand in one scene before one camera that looks down 25 degrees, and are written as two pictures. She stands, walks and runs, eight pictures a cycle. She looks at the baby. The walk is the one posed from scratch; the run is posed from scratch too, at 2.2 cycles a second, leaning 11 degrees, with neither foot down for 3 parts in 8 of every step. She stands 45px high in every view, as today's mother does.

**What the player said of it.**
- The rate of the walk, of three shown: "1.7 (b) looks good" (inbox #2214 in woolly-lemur), 1.7 cycles a second in every direction.
- Of the stroller as one solid thing: "turning looks good now" (inbox #2219 in sandy-ibis).
- Of her face with a nose and the one-sided haircut: "okay I like the new face -- gives here personality?" (inbox #2224 in mossy-badger).
- Of the run and the arms as they are now they have not spoken.

**Tried and not kept.**
- A camera at 40 degrees for the stroller and a nearly level one for her, with a handle placed anew for each view: the handle warped as the stroller turned.
- 20 degrees, where the hood hides the bar going south, and 30, where her face is bowed under her hair.
- A standing foot that never slides, at 2.2 to 3.4 cycles a second: too fast.
- Arms a quarter longer, which seemed to sag.
- Posts and long tubes under the tub: from the front the stroller stood on legs.
- Her standing 48 to 49px high. One number scales her as a whole now, the stroller keeping its size.
- A longer stride, which slid 2px a step walking east and none running, but put her front shoe on the stroller's rear wheel. From the side at least 2px of ground show between them now.
- A shorter reach alone: it dropped her hips and pushed her bent knee through the coat. In the walk she leaves over the toe's tip instead.
- Clips as GIFs: three to four times the 1 MB a file may have. They are animated WebP.

**Her views are rendered in all eight directions**, since her haircut is one-sided (inbox #2222 in sandy-ibis). The stroller is the same on both sides: rendered to the west it is at most 1.6 of 255 apart from its mirrored picture, so it keeps five views and the mirror.

**Measured.** 136 pictures of her pushing in place of 15. Her atlas page, with today's carrying pictures, is 915 KiB in place of 158; the stroller's is 37 KiB in place of 26, or 114 with turning wheels, which hardly read at the size on screen. A standing foot slides 3.5, 12 and 17px a step walking (east and west, diagonals, north and south) and 1, 10 and 14 running, since the camera shortens the steps that go away from it. South-east and south-west the near wheel still covers up to 4px of her front shoe, as it stands nearer the camera, and from the side the near wheels stand about 2px under the row of her shoes.

**Against an earlier word of the player's, and theirs to settle:** going south the bar and her hands show above the hood. Of today's stroller the player wrote that the handle "is shown in the south facing stroller when it should be hidden" (minty-hedgehog #442), and approved its repair (snowy-raven #614). It shows because it is one solid bar with her hands on it.

**What the game would need:** eight views of her, pictures for the run, and the stroller placed by the offset of the view that is drawn and not by one that turns smoothly, or the bar leaves her hands between two directions: 28, 0 east; 20, 8 south-east; 0, 12 south; 20, -8 north-east; 0, -12 north; the first number reversed to the west.

The script, the pose tables, the clips and the commands are in `docs/evidence/golden-magpie-blender-mother-2026-12-13/`.
