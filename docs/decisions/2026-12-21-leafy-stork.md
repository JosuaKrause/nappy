# leafy-stork — Both parents walk in 32 pictures, and the standing foot stays put going sideways · 2026-12-21

The first part of leafy-stork, pull request #2535: the mother and the father pushing the stroller. The crowd, the policeman, the guard and the robber still walk in eight pictures.

**The player's words**, direct quotes: "I don't think we need to have any sliding at all" (inbox #2499 in plush-beaver); "only the 32 images going westward" have "her feet properly planted. all the other versions slide" and "with vertical movement the planting requirements are less strict so we can also play around with the speed / letting things slide a little bit" (inbox #2515 in olive-hawk).

**Built.**
- 32 pictures to a cycle of two steps, in all eight directions, seen from the 25 degrees they had. Every fourth is the picture from before, pixel for pixel. The run, standing, carrying and the stroller's own pictures are as they were.
- One step rate in every direction, each model's own stride: 1.96 cycles a second for her at 92 px a second, 1.90 for him, whose stride is longer. It takes the place of the 1.7 the player had picked ("1.7 (b) looks good", inbox #2214 in woolly-lemur), since at that rate her standing foot slides.
- The parent, the stroller and both shadows are drawn together where the picture belongs, at most 0.76 px from where they stand (0.73 for her, 0.757 for him, whose stride is longer), and the picture is chosen for every drawn frame. The game ticks 30 times a second and she covers two pictures in a tick, so a picture chosen by the tick would still drag the foot by up to 3 px.
- `Stride` (`src/visuals/stride.gd`) holds how many pictures a figure's walk has; the crowd and the other walkers ask it too, still with eight.
- `--step-rate <sideways> <up and down>` tries other rates; 1 and 1 ships.

**Measured in the running game.** The standing foot strays 0.6 to 0.9 px going east (6.6 to 9.5 before), 0.5 to 0.7 for him; going north 14 px (22 to 24 before), which snowy-ferret's speeds make less. Her sheet is 2.03 MB in memory (0.91 before) and 543 KB on disk, his 2.19 and 585; a run loads one of the two. The clips: `docs/evidence/leafy-stork-parents-walk-in-32-2026-12-21/`.

**Rejected.** Models rendered from another camera for the walk up the screen: the player saw no difference between the three. Fewer pictures: 8 and 16 slide.

**Picks, open to the player's overturn.** His own stride and not hers; the setting leaves the run alone; on a slant both its numbers count; the step rate of 1.96 in place of 1.7.
