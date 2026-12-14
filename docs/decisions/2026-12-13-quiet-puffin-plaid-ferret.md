# quiet-puffin — The modelled policeman takes the place of the drawn one · 2026-12-14

The policeman's part of two items, "The people who chase her run" (quiet-puffin) and "Soldiers and police walk the library's walk" (teal-osprey). The player's yes to him and the pick of the sprint: "Walking policeman looks good" and "Spring looks better", corrected to "*sprint" (inbox #2239 in velvet-ferret).

**Built.** Everybody the game drew with the policeman's pictures is the modelled man: the one a torn poster sends (days 4 to 8), the one behind the thief (day 3), the unmarked van's man (day 8), the officers who close the park (day 12) and the badge. 216 pictures, six poses in eight directions, none mirrored, each with its own long shadow; the 32 drawings are deleted. One class, `ModelledFigure`, holds which picture a pose, a direction and the ground covered come to, and asks nothing about who he is. The guard and the robber share that and each needs more: a mirrored west, since both were modelled in five views (81 pictures and 511 KiB of the events' page saved for the guard); a jog for the guard, who leaves at it; and the robber's own poses, waiting with his hands in his coat, warning with both hands out and fleeing with the bag. Evidence: `docs/evidence/quiet-puffin-policeman-in-game-2026-12-14/`.

**What it showed.** The run logs of four scenes, before and after at one seed, hold the same lines at the same times; in the fifth the thief and the policeman start 11 px further out. The events' page grows from 3.9 to 5.7 MiB and the shadows' from 0.8 to 2.3, about 11 ms more at startup; frame time with two officers on the street shows no difference that nine noisy pairs of runs could tell (medians 12.3 and 12.6 ms).

**Found on the way.** Reading in the guard's script put the guard's green on the policeman's sleeves and trousers, since it sets the colors of the policeman's script; his render gives him his own back. It showed in the first film of a chase and in no check.

**Picks, open to the player's overturn.**
- His arm comes out in the last 38 px before her, the length of his lunge, and never for a passer-by the van's man takes.
- One cycle of his walk covers the crowd's 54 px and of his run 86.7. So an officer at 80 px a second takes three steps a second, and his walk slides as on the page the player said yes to.
- He walks off after a lost chase, at 100 px a second. "Chase should not be walking the other one looks good" (inbox #2239 in velvet-ferret) answered how the guard leaves his roadblock, at 130, and is read as the guard's alone. Of the robber, who leaves at this policeman's own 100, the player picked the fast walk over the jog: "For walking off I'd say A it looks like he's stomping away angrily" (inbox #2241 in dappled-kestrel).
- The badge shows his lunge, a seventh smaller than it was.
- The passer-by he holds keeps the old drawing and steps as one of his legs passes the other.

**His long shadow counts when he is placed.** Sited by his picture alone, his shadow was in view on the frame he is made from 23 of 48 directions, against "they spawn *offscreen*" and "I don't want any pop in" (olive-hedgehog). With it he starts up to 17 px further out and comes into view up to 0.13 s later; from the moment he is in view until he has her is the same to one tick, 2.4 s with her standing still. Of the 150 policemen torn posters send on 6 seeds (days 4 to 8) none is lost, and 54 start elsewhere, each from the same direction and 5 to 12 px further out.

**A copy of an event's picture puts no shadow down.** The lost day's picture of what ended it laid his old oval over the long one; only the event's own canvas and the nodes a look draws its parts on (a roadblock's band, its far guard, a spread's slices) put one down, which takes a second oval off everybody drawn by hand there too, and the car crash's own shadow picture. A check asks every row of the catalogue for it, and another that what is drawn on those nodes keeps its shadow in play.

**Rejected.** A page of his own: every page is held from startup, so it would save nothing and add a texture to change to. Asking whether she has met him by his new canvas, 44×50 against 34×44, which would change the answer for the width of his widest pose: his old size is a constant of its own. Keeping the bob: his legs carry him.

**Not tried.** Sixteen pictures a cycle; trimming the empty part of his canvases, which are about half of the page's growth; a phone.
