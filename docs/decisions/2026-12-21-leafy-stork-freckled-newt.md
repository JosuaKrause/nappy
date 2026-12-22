# leafy-stork — The people in the city walk in 32 pictures, and a foot going sideways stays put · 2026-12-21

The second part of leafy-stork, after the mother and the father (the record leafy-stork): the people who walk in the city, pull request #2548. The policeman, the guard and the robber are left in the queue.

**The player's words**, direct quotes: "so with the speed of people walking and the player walking I don't think we need to have any sliding at all" (inbox #2499 in plush-beaver); of the clips, "only the 32 images going westward [...] actually have her feet properly planted"; and "I think with vertical movement the planting requirements are less strict so we can also play around with the speed / letting things slide a little bit" (inbox #2515 in olive-hawk).

**Built.** Both walks of the crowd's people have 32 pictures to a cycle of two steps in place of 8, with the long shadow of each, and a person is drawn where the picture that shows belongs, in every drawn frame. The grown-ups who leave a closed park on day 12 are the same people. A cycle covers the 34.9 px the model's own legs cover, where it covered 54. The 288 pictures the game had are every fourth of the new ones.

**Measured** in the running game: the standing foot strays 0.5 px going east and west, where it strayed 15.6 to 16.1, and 6.3 going north (21.8). On a slant it is 4 px, from the model only. They take 1.3 to 2.1 cycles a second at the 46 to 74 px a second they walk (0.9 to 1.4 before). The crowd's and the shadows' sheets take 4.4 MB more in memory and 590 KB more to download, on the same two pages. A frame costs 0.3 ms more with 25 people on the screen and 0.15 ms more with 7, on a busy desktop; no phone was measured. Nobody walks elsewhere than before: the whole crowd is the same at every tick in three cities on days 1, 9 and 14. Evidence: `docs/evidence/leafy-stork-crowd-walks-in-32-2026-12-21/`.

**What it replaces:** the pedestrians' cycle of 54 px (teal-osprey), a proposal that followed the player's pick for the mother ("1.7 (b) looks good", inbox #2214 in woolly-lemur). At that rate the foot slides.

**Rejected.** Counting a person's steps along the street alone when they step aside: the foot then slides sideways the whole way. Drawing everybody anew in every frame: only who may be seen is, and somebody just off the screen once a tick. Rendering the western views too: they stay the eastern ones mirrored, now half a cycle on, so that nobody changes legs in turning.

**Picks, open to the player's overturn.** The quicker steps; up to three cycles a second for the half second somebody steps aside; the mirrored western views.

**Known.** The arithmetic of drawing between two ticks stands in `PushingFigure` and in `WalkerFigure`; the three men's pull request is the third user and lifts it into one place, and their shadows probably need a second page.
