# quiet-puffin — The modelled policeman takes the place of the drawn one · 2026-12-14

The policeman's part of two items, "The people who chase her run" (quiet-puffin) and "Soldiers and police walk the library's walk" (teal-osprey). The player's yes to him and the pick of the sprint: "Walking policeman looks good" and "Spring looks better", corrected to "*sprint" (inbox #2239 in velvet-ferret).

**Built.** Everybody the game drew with the policeman's pictures is the modelled man: the one a torn poster sends (days 4 to 8), the one behind the thief (day 3), the unmarked van's man (day 8), the officers who close the park (day 12) and the badge. 216 pictures, six poses in eight directions, none mirrored, each with its own long shadow; the 32 drawings are deleted. One class, `ModelledFigure`, holds which picture a pose, a direction and the ground covered come to, and asks nothing about who he is, so the guard and the robber are each another set of its data. Evidence: `docs/evidence/quiet-puffin-policeman-in-game-2026-12-14/`.

**What it showed.** The run logs of five scenes, before and after at one seed, hold the same lines at the same times. The events' page grows from 3.9 to 5.7 MiB and the shadows' from 0.8 to 2.3, about 11 ms more at startup; frame time with two officers on the street shows no difference that nine noisy pairs of runs could tell (medians 12.3 and 12.6 ms).

**Found on the way.** Reading in the guard's script put the guard's green on the policeman's sleeves and trousers, since it sets the colors of the policeman's script; his render gives him his own back. It showed in the first film of a chase and in no check.

**Picks, open to the player's overturn.**
- His arm comes out in the last 38 px before her, the length of his lunge, and never for a passer-by the van's man takes.
- One cycle of his walk covers the crowd's 54 px and of his run 86.7. So an officer at 80 px a second takes three steps a second, and his walk slides as on the page the player said yes to.
- He walks off after a lost chase; the guard's jog (the player's word on the guard) is not read as a word on him.
- The badge shows his lunge, a seventh smaller than it was.
- The passer-by he holds keeps the old drawing and steps as one of his legs passes the other.

**Rejected.** A page of his own: every page is held from startup, so it would save nothing and add a texture to change to. Siting him by his new canvas: 44×50 against 34×44 would put him down further off and start his chase later, so his old size is a constant of its own. Keeping the bob: his legs carry him.

**Not tried.** Sixteen pictures a cycle; trimming the empty part of his canvases, which are about half of the page's growth; a phone.
