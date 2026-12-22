# leafy-stork — The policeman, the guard and the robber walk in 32 pictures, and a foot going sideways stays put · 2026-12-22

The third and last part of leafy-stork, after the parents (the record leafy-stork) and the people of the city (leafy-stork-freckled-newt): the three men who are drawn from a model and chase, hold or close a park.

**The player's words**, direct quotes. Of clips of the walk of 8 and of 32: "police -> 32", and, once a jump where the clip started over was gone, "police looks good now" (inbox #2552 in fluffy-koala). The second was said after the player had been told that going up the screen about 4 px of slide a step are left in the policeman; measured in the running game it is 10 to 11. The approval that covers what it is now is the later one, of clips of all three in the running game at commit 07372a858, which show men going up and down: "the movements look good. putting up the barrier doesn't look as good as in the old version because back then it was about getting something not something realistic looking. but for now we can keep the movements -- we just have to think about how the barrier putting up will look like" (inbox #2592 in tiny-pelican). So the walks are approved and have no review item; how the officers put up the barrier round a park is work of its own and is as it was. Up and down the screen a foot may slide a little (inbox #2515 in olive-hawk).

**Built.**
- 32 pictures to a cycle of two steps, in every direction, for each man's walk, for the policeman and the guard walking somebody off, and for the robber coming at her slowly. Every fourth is the picture the game had, on the canvas it had.
- 16 long shadows a walk, each laid on the ground its own picture belongs on, so that the shadow's foot is the figure's.
- One step rate in every direction: a cycle covers the 38 px the men's own legs cover, where it covered 54. That is 2.1 cycles a second for an officer at a park (1.5 before) and 2.6 for a man walking off (1.9).
- They are drawn in every drawn frame while they walk, on the ground where the picture that shows belongs, at most 0.6 px from where they stand. A man who covers no ground stands.
- Drawing between two ticks is one piece now, `DrawnStep` (`src/visuals/drawn_step.gd`), which the parents, the people of the city, the officers and the events use.
- The three have a page of their own, `men`, beside the events', held from the start like every other.

**Measured** in the running game, the standing foot's stray in px (before in brackets): going sideways 0.4 to 0.6 (12 to 13.5), up and down 10 to 11 (23.5 to 25.5), at a slant 4.5 (17). In one standing of seven the guard's foot strayed 1.3, most of it in the picture it lands in. **Up and down it is 10 to 11 px and stays that**: nobody goes slower up the screen (inbox #2565 in fluffy-koala). The sheets take 31.3 MB in memory and 3.66 MB of download where they took 20.4 and 2.38, the events', the men's and the shadows' together. Draw calls are the same with two officers on the screen and with the robber. One man who walks costs about 0.2 ms a frame, and 0.35 while his halo is drawn, on a busy desktop; no phone was measured. If that is too much, drawing him between two ticks goes first (`PursuerLook._picture_never_settles()` answering no). Evidence: `docs/evidence/leafy-stork-men-walk-in-32-2026-12-21/`.

**What it replaces:** the cycle of 54 px in the walks (quiet-puffin), which followed three steps a second and not the legs. It answers the third question of the review item quiet-puffin, whether the policeman's sliding feet bother: he slides less than half as far up and down, and not sideways.

**Rejected.**
- All pictures on the events' page: it does not fit (a page is at most 2048 px a side).
- 32 shadows a walk: by their area they do not fit on the shadows' page either, and would need a second one. The bake with them was stopped before its end, so that is worked out and not measured. With 16 the shadow's foot stands where his does, and only its legs change every other picture.
- His pictures drawn on the tick: between two ticks a foot would be dragged by up to 3 px.

**Picks, open to the player's overturn.** The quicker steps of all three. With them, the passer-by a man holds steps 1.4 times as quick too, since their two pictures change with his step. 16 shadows a walk. The page of their own. **The runs stay at 8 pictures**: the model's run drags the foot 10.8 px for about 0.14 s a step, where the walk of 8 dragged it 12 to 13.5 for about 0.34. In 32, all their runs would be 744 more pictures and 960 more shadows, the robber's plain run alone about 1.1 and 1.3 MB of memory.

**Known.** A man who is held still while he holds somebody stays in the middle of his step, since no picture of holding has both feet down. The passer-by in a man's grip is drawn where they stand and not moved by the up to 0.6 px he is. Of each picture much is empty canvas, which the entry leafy-ferret (every picture cut to its outline) takes away.
