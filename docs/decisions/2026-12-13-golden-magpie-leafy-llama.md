# golden-magpie — The run's parent pushing the stroller is drawn from the models, in eight directions · 2026-12-14

The item "Both parents and the stroller in the game", but for the pictures of a parent carrying the baby and the long shadows of the parents and the stroller, which the entry keeps. The mother and the father pushing the stroller, and the stroller, are drawn from the models of the records golden-magpie, golden-magpie-speckled-dolphin and golden-magpie-amber-alpaca: standing, a walk of eight pictures and a run of eight, in all eight directions, none mirrored. The player asked for both to be redone (inbox #2201 in bouncy-hedgehog). Nothing is modelled anew, and no rule, speed or collision shape changed: the same run before and after puts her in the same places.

**Putting them in now is the session's pick, and not the player's word.** Their yes was to the chins in the diagonals and the place of her head (inbox #2297 in tiny-lemur). Before it they had said "turning looks good now" of the stroller (inbox #2219 in sandy-ibis) and "that player version looks good but her head on the sideview is still stretched out forward" of her (inbox #2262 in sandy-heron). Nobody has asked them of the whole since, so both review items keep the question whether the models may take the place of the drawn pictures, and how far each nods, her ponytail, her arms and her run are open in them.

**Two things undo what the player asked for in words, and wait for their answer:**
- From the side the near wheels stand 2 pixels under her shoes, and "the wheels of the stroller and the feet of the woman need to be on the same height" (PLAYTEST-65). The stroller 2 pixels higher would put them level and the bar 2 pixels over her hands.
- Going south the bar and the hands show above the hood, and the handle "is shown in the south facing stroller when it should be hidden" (minty-hedgehog #442), whose repair they approved (snowy-raven #614). A hood 3 pixels higher would hide the bar, and the hands with it.

They are asked with a picture of each, `wheels-under-the-shoes.png` and `bar-above-the-hood.png` in the evidence folder, and the drawing is the model's until they answer.

**The stroller stands where the view that is drawn has it**, and not at a place that turns smoothly with her facing as before. In the models both hands are on the bar in every picture, with the stroller at one place for each direction, so a place between two of them takes the bar out of the hands. Its shadow, the baby's mark and the debug overlay ask for the same place. Between two directions the parent, the stroller and its shadow change together, in one tick.

**The picture follows the ground covered.** The walk is 1.7 cycles a second at her walking speed, the player's pick (inbox #2214 in woolly-lemur), and the run 2.2, as it was posed. Both begin on the same foot and share one place in the step, so going over to a run in the middle of a step goes on with that step. The run's pictures show from a tenth over her walking speed: at the walking speed itself rounding would make her flicker between the two.

**A class of its own, `PushingFigure`, and not the one that draws the policeman.** `ModelledFigure` (the entry quiet-puffin) answers a pose, a direction and the ground covered, with a cycle for each pose and one figure. Here two gaits share one place in the step, the speed and not a state says which, and there are two things to a picture, the stroller with its wheels, its place and which of the two is nearer. Adding those would give the policeman's class four things he has no use for.

**Cost.** A frame still takes two draws, one for the parent and one for the stroller, each from its own page. A parent's page holds 151 pictures where it held 30: the mother's goes from 168×242 to 542×418, the father's to 444×574, 0.16 to about 1 MB in memory and 66 to 260 and 279 KB to download. The stroller's goes from 104×66 to 212×174. A run still loads only the page of the parent it draws, which takes a few milliseconds at startup. No phone was measured. Each new picture is on that page alone, and nothing went to the crowd's.

**Picks open to overturn.**
- **She and he nod by 12 degrees**, the smallest of the three sizes shown, which every other picture has.
- **The ponytail hangs still.** Swinging, it moves by a pixel to either side, which hardly shows from the side.
- **The run as it is posed.** It has not been judged.
- **The stroller's wheels turn**, since the player wants spokes that are drawn to turn (inbox #2264 in sandy-heron), which was said of the cars. They roll as the crowd's cars' do, by `RollingWheels`: three pictures, each a third of the way from one spoke to the next, and one step in 8 pixels of ground, so that no tick skips a picture even at a run and the wheel never seems to roll backward. Little of it shows: two pictures differ by at most 34 of 255 in any pixel, and going north and south nothing inside a wheel is seen, so there is one. Still wheels would save 12 small pictures.
- **The near wheel covers the tip of the front shoe** in the southern diagonals, which comes from the camera.
- **No picture is mirrored, the stroller's included**, though its mirrored ones differ from the true ones by less than 2 of 255 on average: one rule for both, and the light stays on one side.

**Tried and not kept.** Pictures cut to each view's own height: the ground would then be a different number of rows over the lower edge in every view, so the code would hold a table for it. All pictures of a figure have one height, at the cost of a few empty rows on the page. The wheels turned by the road they truly cover, in four pictures to the half turn: at a run a tick took them on by more than half the way to the next spoke, which reads as flicker and neither as forward nor as back.

**The ovals stay for now, under the parent and under the stroller.** The player was told that the mother and the father get their long shadows when they go in (the message shown in inbox #2254 in freckled-pelican), and they go in without: the shadows need pictures of their own for every step, and the figures did not wait for them. The entry keeps them as an item.

**The drawn pictures of the pushing parents and the stroller are deleted**, with their atlas lines: 35 SVGs and the PNGs made from them. Those of a parent carrying the baby stay, so the escape shows the mother with her old bob until the item is built. The authoring copies under `docs/graphics-creation/player/` stay as what the models were made after. The thought bubble that tells her to use the crosswalk shows the new stroller. Its bar has the two gaps there that the hands close in the street; at the bubble's half size they hardly show, and a picture without them would be one more to render.

The pictures, the scripts, the clips and the commands are in `docs/evidence/golden-magpie-parents-in-game-2026-12-14/`.
