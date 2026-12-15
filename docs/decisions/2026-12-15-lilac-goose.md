# lilac-goose — Nothing of somebody sent at her is in view before they come in, the arrow over them too · 2026-12-15

**The player's words it serves**: "they spawn *offscreen*" and "I don't want any pop in" (olive-hedgehog). Nobody asked for this fault; it was found while the modelled robber went into the game (the record quiet-puffin-azure-ibis).

**What was wrong.** Whoever is sent at her takes a first step on the tick they are made, before they are drawn. The box a place out of her view is chosen by has room for that step, but the arrow over a danger's head was merged in after it, with room for the bob alone. The cyclist's step is 5.5 px, and the tip of the arrow over them was in view on the first drawn frame from 15 of 48 directions, all from below her. The longest step is the fire engine's, 6.3 px, which the room of 6.5 clears.

**Built** (#2383). The arrow's rectangle gets the room the rest of the box has (`EventFootprints`), so the footprint of those sent at her is 4 px taller at the top and no wider, but for the schoolchildren and the street chase, whose boxes already reach above their arrow. Six narrow rows that are not sent at her, the yeller, the busker, the poster crew, the mouse, the burnt shell and the pigeons, are 1 to 5 px wider on each side as well. `tests/test_no_pop_in.gd` asks the first step of those sent at her on open ground and of the fire engine on the road; without the fix it fails for the cyclist.

**What it costs.** On open ground a start that changes is at most 6.6 px further out, 0.05 s of the row's own speed. On the streets of 6 seeds a cyclist, a loose dog or a dog walker starts where they did at 5184 of 6480 places and 4 px further out at 1176; 120 have no place, before and after. Of 330 torn posters the same 7 send nobody.

**Pick, open to the player's overturn:** the arrow takes the box's own room, which is 1.25 px more than the least that clears every row, so that no number is the arrow's alone.

**The limit.** Where the game draws fewer than 30 frames a second, two steps can be taken before the first drawing, 11 px for the cyclist, which is more than the room. It was so before; by reading, not measured.
