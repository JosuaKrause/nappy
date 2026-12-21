priority: now
after: 2026-12-19-curly-marmot
after: 2026-12-14-golden-pelican

# leafy-stork — No foot slides: the step rate follows the ground, once the player has seen the clip again · filed 2026-12-21

**The player's words** (the playtest file is `docs/playtests/2026-12-21-plush-beaver.md`, inbox #2499 in plush-beaver), said in the session chat, unprompted. Direct quote: "so with the speed of people walking and the player walking I don't think we need to have any sliding at all. can you show the non-sliding animation again?"

**Read as** (the assistant's reading, not the player's words):
- The player leans toward a walk in which the foot on the ground stays where it was put down, with no sliding at all, for her pushing the stroller and for the modelled people walking in the crowd: at the speeds they walk, the faster steps a planted foot needs are fine.
- The decision waits on their look at the clip again. **Open, for the player: after seeing the walk where the feet do not slide again, is it a yes?** The clip of the three rates first shown on pull request #2208 is posted again as a comment on the page of pictures #2231 ("The walk where the feet do not slide"): A, 1.3 walking cycles a second in every direction (a cycle is two steps); B, 1.7 in every direction, the rate in the game now, where her standing foot slides 3.5 px a step going east or west, 12 on the diagonals and 17 north and south; C, the foot stays put, 1.8 cycles a second going east and 2.9 going north. Until the answer, nothing changes in the game.
- If it is a yes, the step rate follows the ground covered in each direction, so that a standing foot stays put: for the mother with the stroller (and the father, who walks as she does, the record golden-magpie-speckled-dolphin), and for the modelled pedestrians, whose foot slides 10, 14 and 16 px a step today (east, diagonal, north or south; the record teal-osprey), and the other modelled people who walk, the policeman of quiet-puffin's question among them.
- **A yes answers two review items, which this filing does not close:** teal-osprey ("Do the new pedestrians walk right", which asks whether their sliding foot bothers the player) and the third question of quiet-puffin ("Does it bother you that his feet slide as he walks up or down the screen?", of the policeman). Each is closed by the pull request that builds the yes, or by the player's answer on it; a no leaves both as they are.

**What it replaces, if it is a yes.** The rate of 1.7 cycles a second in every direction, which the player picked of the three shown ("1.7 (b) looks good", inbox #2214 in woolly-lemur; the record golden-magpie, which also lists "a standing foot that never slides, at 2.2 to 3.4 cycles a second: too fast" among what was tried and not kept, an earlier try at higher rates than C's), and the pedestrians' one cycle for every 54 px of ground in every direction (`CYCLE` in `src/crowd/walker_figure.gd`), which the record teal-osprey built as a proposal following the mother's rate. The player's new words are theirs and change their own pick; the decision is still theirs on seeing the clip.

**Waits:** the `after:` lines name curly-marmot, whose steps come before the new streets, and golden-pelican, whose step G switches them on, the orchestrator's reading of "most important for now is getting the rectangular tiles and the new street / sidewalk design we agreed upon" (inbox #2475 in lilac-hedgehog) that the queue's other held entries carry. The question to the player waits on nothing. The entry polite-raven (her and the stroller drawn in sixteen ways) changes how many directions she has; a rate that follows the ground is worked out for each direction she is drawn in, whichever lands first.

**The band `now`** is the filer's proposal: the words were said in the session chat, unprompted, and the note does not say they came from a run of the game, so the default for a note from playing (olive-koala 11) does not set it; the player named no band. `now` because the question to the player is asked at once (the clip is posted on #2231) and a yes changes walks the player sees on every day.

**Items.**
1. [the-step-rate-follows-the-ground.md](the-step-rate-follows-the-ground.md)

**Proposed, not asked for:** that every modelled person who walks is covered, the policeman, the guard and the robber included (quiet-puffin says an answer for the policeman is one for the other two); that the cost in redraws is measured and reported, not used to hold the change back. The plainer alternative is the mother and the crowd's pedestrians only.
