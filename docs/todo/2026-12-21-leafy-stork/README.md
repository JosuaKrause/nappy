priority: now
after: 2026-12-21-snowy-ferret

# leafy-stork — No foot slides: each walk's pictures and stride hold the standing foot · filed 2026-12-21

**The player's words** (the playtest file is `docs/playtests/2026-12-21-plush-beaver.md`, inbox #2499 in plush-beaver), said in the session chat, unprompted. Direct quote: "so with the speed of people walking and the player walking I don't think we need to have any sliding at all. can you show the non-sliding animation again?" Their further words, after the clip was shown again, are the entry snowy-ferret's: "We could do different speeds for different directions" and "are you sure your C clip doesn't slide? is the model sliding?" (inbox #2502 in spry-lynx).

**Read as** (the assistant's reading, not the player's words):
- The player leans toward a walk in which the foot on the ground stays where it was put down, with no sliding at all, for her pushing the stroller and for the modelled people walking in the crowd.
- A foot planted in every direction is reached through snowy-ferret: things go slower on the screen up and down, so one step rate serves every direction. So the question whether clip C of pull request #2208 is a yes falls away, and the aim is that no walk steps quicker going up and down: it holds for the models seen from 25 degrees (the parents, the policeman, the guard and the robber) only once their pictures are rendered from 40 degrees or their stride is longer, which is not settled.

**What is left here** (the filer's reading): the walks themselves, so that the standing foot stays put under snowy-ferret's speeds, and the two review items about sliding feet. Clip C's foot does not stay put: eight pictures to a cycle of two steps drag the standing foot along while each is held. The stroller's wheels slide too, an item of its own.

**Open, for the player:** which walk of pull request #2504 is a walk whose foot stays put for you? Going east the assistant's pick is E (32 pictures, held). Going north three rows are shown: K, today's figure at 2.97 cycles a second; M, her pictures from the street's 40 degrees at 1.96; N, a longer stride, really a slow run, from behind only. The assistant's pick is M. Neither is answered, and the walks are not built until they are.

**What it replaces, if it is built.** Eight pictures a cycle, for her (the record golden-magpie) and for the pedestrians (teal-osprey); the pedestrians' one cycle for every 54 px of ground (`CYCLE` in `src/crowd/walker_figure.gd`), which teal-osprey built as a proposal following the mother's rate; and, as far as her model's stride asks a rate other than the one the player picked ("1.7 (b) looks good", inbox #2214 in woolly-lemur), that pick.

**Waits:** the one `after:` line names snowy-ferret, whose speeds the walks are fitted to; snowy-ferret itself has no `after:` line and waits for golden-pelican's step G, the switch to the new streets. The wheels' item needs neither the speeds nor the answer on the walks (the filer's reading). The entry polite-raven (her and the stroller drawn in sixteen ways) doubles her pictures; whichever lands second takes the other's counts.

**The band `now`** is the filer's proposal: the words were said unprompted and the player named no band; what is built here changes walks the player sees on every day.

**Items.**
1. [the-walks-hold-the-standing-foot.md](the-walks-hold-the-standing-foot.md)
2. [the-strollers-wheels-turn-by-the-ground.md](the-strollers-wheels-turn-by-the-ground.md)

**Proposed, not asked for:** that every modelled person who walks is covered, the policeman, the guard and the robber included (quiet-puffin says an answer for the policeman is one for the other two); that the stroller's wheels are fixed, which the player did not ask for; that the cost on the picture sheets and in redraws is measured and reported, not used to hold the change back. The plainer alternative is the mother and the crowd's pedestrians only.
