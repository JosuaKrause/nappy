# lilac-goose — Nothing of somebody sent at her is in view before they come in, the arrow over them too · 2026-12-15

**The player's words it serves**: "they spawn *offscreen*" and "I don't want any pop in" (olive-hedgehog). Nobody asked for this fault; it was found while the modelled robber went into the game (the record quiet-puffin-azure-ibis).

**What was wrong.** Whoever is sent at her takes a first step on the tick they are made, before they are drawn. The box a place out of her view is chosen by has room for that step, but the arrow over a danger's head was merged in after it, with room for the bob alone. The cyclist's step is the longest, 5.5 px, and the tip of the arrow over them was in view on the first drawn frame from 15 of 48 directions, all from below her.

**Built** (#2383). The arrow's rectangle gets the room the rest of the box has (`EventFootprints`), so a footprint with an arrow is 4 px taller at the top and no wider. `tests/test_no_pop_in.gd` asks the first step of every row that moves; without the fix it fails for the cyclist.

**What it costs.** On open ground a start that changes is at most 6.6 px further out, 0.05 s of the row's own speed. On the streets of 6 seeds a cyclist, a loose dog or a dog walker starts where they did at 5184 of 6480 places and at most 16 px further out at 1176; 120 have no place, before and after. Of 330 torn posters the same 7 send nobody.

**Pick, open to the player's overturn:** the arrow takes the box's own room, which is 1.25 px more than the least that clears every row, so that no number is the arrow's alone.
