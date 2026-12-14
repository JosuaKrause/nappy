# golden-magpie — The run's parent pushing the stroller is drawn from the models, in eight directions · 2026-12-14

The item "Both parents and the stroller in the game", but for the pictures of a parent carrying the baby, which the entry keeps. The mother and the father pushing the stroller, and the stroller, are drawn from the models of the records golden-magpie, golden-magpie-speckled-dolphin and golden-magpie-amber-alpaca: standing, a walk of eight pictures and a run of eight, in all eight directions, none mirrored. The player asked for both to be redone (inbox #2201 in bouncy-hedgehog) and said yes to the last thing that waited, the faces in the diagonals and the place of her head (inbox #2297 in tiny-lemur). Nothing is modelled anew, and no rule, speed or collision shape changed: the same run before and after puts her in the same places.

**The stroller stands where the view that is drawn has it**, and not at a place that turns smoothly with her facing as before. In the models both hands are on the bar in every picture, with the stroller at one place for each direction, so a place between two of them takes the bar out of the hands. Its shadow, the baby's mark and the debug overlay ask for the same place. Between two directions the parent, the stroller and its shadow change together, in one tick.

**The picture follows the ground covered.** The walk is 1.7 cycles a second at her walking speed, the player's pick (inbox #2214 in woolly-lemur), and the run 2.2, as it was posed. Both begin on the same foot and share one place in the step, so going over to a run in the middle of a step goes on with that step. The run's pictures show from a tenth over her walking speed: at the walking speed itself rounding would make her flicker between the two.

**A class of its own, `PushingFigure`, and not the one that draws the policeman.** `ModelledFigure` (the entry quiet-puffin) answers a pose, a direction and the ground covered, with a cycle for each pose and one figure. Here two gaits share one place in the step, the speed and not a state says which, and there are two things to a picture, the stroller with its wheels, its place and which of the two is nearer. Adding those would give the policeman's class four things he has no use for.

**Cost.** A frame still takes two draws, one for the parent and one for the stroller, each from its own page. A parent's page holds 151 pictures where it held 30: the mother's goes from 168×242 to 542×418, the father's to 444×574, 0.16 to about 1 MB in memory and 66 to 260 and 279 KB to download. The stroller's goes from 104×66 to 254×217. A run still loads only the page of the parent it draws, which takes a few milliseconds at startup. No phone was measured. Each new picture is on that page alone, and nothing went to the crowd's.

**Picks open to overturn.**
- **She and he nod by 12 degrees**, the smallest of the three sizes shown, which every other picture has.
- **The ponytail hangs still.** Swinging, it moves by a pixel to either side, which hardly shows from the side.
- **The run as it is posed.** It has not been judged.
- **The stroller's wheels turn**, four pictures to the half turn, since the player wants spokes that are drawn to turn (inbox #2264 in sandy-heron), which was said of the cars. Still wheels would save 24 small pictures.
- **No picture is mirrored, the stroller's included**, though its mirrored ones differ from the true ones by less than 2 of 255 on average: one rule for both, and the light stays on one side.

**Tried and not kept.** Pictures cut to each view's own height: the ground would then be a different number of rows over the lower edge in every view, so the code would hold a table for it. All pictures of a figure have one height, at the cost of a few empty rows on the page. Laying the stroller's shadow as the model's own, long as the crowd's is: it needs new pictures, and the item is the figures.

**The drawn pictures of the pushing parents and the stroller are deleted**, with their atlas lines: 35 SVGs and the PNGs made from them. Those of a parent carrying the baby stay, so the escape shows the mother with her old bob until the item is built. The authoring copies under `docs/graphics-creation/player/` stay as what the models were made after. The thought bubble that tells her to use the crosswalk shows the new stroller. Its bar has the two gaps there that the hands close in the street; at the bubble's half size they hardly show, and a picture without them would be one more to render.

The pictures, the scripts, the clips and the commands are in `docs/evidence/golden-magpie-parents-in-game-2026-12-14/`.
