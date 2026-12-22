priority: now

# leafy-stork — Feet stay put going sideways and slide only a little up and down: 32 pictures for each walk · filed 2026-12-21

**The player's words** (the playtest file is `docs/playtests/2026-12-21-plush-beaver.md`, inbox #2499 in plush-beaver), said in the session chat, unprompted. Direct quote: "so with the speed of people walking and the player walking I don't think we need to have any sliding at all. can you show the non-sliding animation again?" Their further words, after the clip was shown again, are the entry snowy-ferret's: "We could do different speeds for different directions" and "are you sure your C clip doesn't slide? is the model sliding?" (inbox #2502 in spry-lynx).

**Read as** (the assistant's reading, not the player's words):
- The player leans toward a walk in which the foot on the ground stays where it was put down, with no sliding at all, for her pushing the stroller and for the modelled people walking in the crowd.
- One step rate serves every direction and no walk steps quicker going up and down. So the question whether clip C of pull request #2208 is a yes falls away. Things go as fast up and down the screen as sideways (the entry snowy-ferret), so a foot slides a little there, which the player allows.

**What is left here** (the filer's reading): the walks themselves, so that the standing foot stays put going sideways, and the two review items about sliding feet. Clip C's foot does not stay put: eight pictures to a cycle of two steps drag the standing foot along while each is held. The stroller's wheels slide too; that is the entry striped-plover.

**The player's answer on the clips** of pull request #2504 (the playtest file is `docs/playtests/2026-12-21-olive-hawk.md`, inbox #2515 in olive-hawk). Direct quotes: "hmm only the 32 images going westward eg from "Planted feet, going east, quarter speed" actually have her feet properly planted. all the other versions slide", then, asked which of three walks up the screen: "I see no difference all three look good to me. I think with vertical movement the planting requirements are less strict so we can also play around with the speed / letting things slide a little bit".

**Read as** (the assistant's reading, not the player's words): sideways a walk has 32 pictures to a cycle of two steps, and the standing foot stays put. Up and down the screen a foot may slide a little, so none of the three walks is needed over the others, and the step rate and the speed there are free to be tried by playing.

**The player's yes** (the playtest file is `docs/playtests/2026-12-21-fluffy-koala.md`), on clips of the walks of 8 and of 32 pictures on pull request #2231. Of the people of the city, direct quote: "it doesn't work without 32. with 8 it just doesn't look good"; of the policeman: "police -> 32", then "even in the 32 the policeman slightly slides or maybe there is a jump in the animation?", and, shown him again without the jump, "police looks good now" (inbox #2552 in fluffy-koala). Read as: 32 pictures for the city's people and for the policeman, with the quicker steps the clips show, and the same for the guard and the robber, whom the page named with him. Going up the screen about 4 px of slide a step are left in the policeman, which the player was told before the last quote. The people still drawn by hand are the entry crisp-chipmunk.

**The assistant's picks, open to the player's overturn:** no model is rendered again from another camera; 32 pictures in every direction, each figure drawn where its picture belongs (row E of pull request #2504); one step rate in every direction, 1.96 cycles a second for her at 92 px a second; the rate up and down the screen a setting.

**What it replaces, if it is built.** Eight pictures a cycle, for her (the record golden-magpie) and for the pedestrians (teal-osprey); the pedestrians' one cycle for every 54 px of ground (`CYCLE` in `src/crowd/walker_figure.gd`), which teal-osprey built as a proposal following the mother's rate; and, as far as her model's stride asks a rate other than the one the player picked ("1.7 (b) looks good", inbox #2214 in woolly-lemur), that pick.

**Waits:** nothing. Up and down the screen the foot may slide. The entry polite-raven (her and the stroller drawn in sixteen ways) doubles her pictures; whichever lands second takes the other's counts.

**The band `now`** is the filer's proposal: the words were said unprompted and the player named no band; what is built here changes walks the player sees on every day.

**Items.**
1. [the-walks-hold-the-standing-foot.md](the-walks-hold-the-standing-foot.md)

**Proposed, not asked for:** that every modelled person who walks is covered, the policeman, the guard and the robber included (quiet-puffin says an answer for the policeman is one for the other two); that the cost on the picture sheets and in redraws is measured and reported, not used to hold the change back. The plainer alternative is the mother and the crowd's pedestrians only.
