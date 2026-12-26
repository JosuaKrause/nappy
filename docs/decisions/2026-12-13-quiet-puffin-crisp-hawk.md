# quiet-puffin — The modelled guard takes the place of the drawn one, everywhere · 2026-12-15

The last part of the entry quiet-puffin, everyone who chases on foot runs the library's run: "Use that running for chasing people ( police soldiers thiefes etc)" (inbox #2204 in bouncy-hedgehog). The player's yes to him is in the playtest velvet-ferret (inbox #2239 in velvet-ferret), his model in the record quiet-puffin-leafy-lynx. With the policeman (quiet-puffin-plaid-ferret) and the robber (quiet-puffin-azure-ibis) everybody who comes after her on foot is drawn from a model and runs, and the entry is closed.

**Built** (#2381). Every guard is the modelled man: the two posted at a roadblock and the one who sets off from it, the one at a checkpoint's hut and at an alley's door, standing or with his hand raised, the one who steps out of a checkpoint, those a torn poster, a task, a patrol car or a van sends, the van's man with a passer-by in his grip, and the masked man on the escape's stairs. The 27 drawings are deleted. `PursuerPose` picks what he is doing, for the chasers and for the roadblock alike; `ModelledFigure` gained the jog.

**One pull request and not two.** The plan was the chases and the roadblocks first, the checkpoints and the van after. Over 12 cities on days 9 to 11 a roadblock with a posted guard is in her view at 41 in 100 of the huts and alley posts, the guard who steps out of a hut comes out beside the one who stays, and the van's man would have changed from one figure to the other as he gripped somebody. So he changed everywhere at once.

**What it showed.** In four scenes at one seed each, a chase, a guard shaken off, a raised boom and the van, the run logs before and after hold the same lines at the same times. His hand is on the passer-by in all eight directions. West is the east mirrored in every pose, rendered as well and compared: no picture differs by more than a pixel; his long shadow is never mirrored.

**Where he starts.** Posted guards have not moved. One sent from out of her sight is placed so that his long shadow is out of view too, as the other two are: on open ground up to 29 px further out, 0.22 s of his run. Of 180 torn posters on the streets of 6 seeds 175 sent a guardsman and 173 do now: a tear that finds no start out of her sight sends nobody, which is the rule (`docs/EVENTS.md`). 5 sent nobody before either, and 2 newly send nobody (seed 5, tear 4, days 9 and 11). 96 start where they did, 73 from 4 to 19 px further out and 4 from 49 to 138; the furthest start is 365 px from her, 345 before. Over 4800 places on sidewalks of 12 cities the places with no start are fewer than before, 69 and not 91 on day 13. The probe behind the first count, `tests/probes/poster_pursuer_starts.gd`, printed the man of the tear before where a tear sent nobody, so that nobody seemed lost and a few seemed to start more than 900 px away; it reads only men who are there now. The roadblock day 13's task puts up is kept up to 11 px further from her view.

**What it costs.** The events' page grows from 9.3 to 10.8 MiB of graphics memory and the shadows' page from 4.3 to 6.2; loading both takes about 7 ms more at startup on one busy computer. No phone, no browser and no frame time was measured.

**Picks, open to the player's overturn.**
- A roadblock's guard and his partner leave at the jog once a chase is over, at their 130 px a second, from "Chase should not be walking the other one looks good" (inbox #2239 in velvet-ferret). Every other guard leaves at 100 and walks.
- He sprints with no arm out and reaches only for the last step, under a tenth of a second, as the policeman and the robber do; the drawn one had his arm out through the whole chase.
- His post and the start of his warning keep the drawn guard's sizes, so that his wider pictures move neither.

**Still drawn by hand beside him:** the passer-by in his grip, on an oval shadow (asked in the review item teal-osprey).

**Evidence:** `docs/evidence/quiet-puffin-guard-in-game-2026-12-15/`.
