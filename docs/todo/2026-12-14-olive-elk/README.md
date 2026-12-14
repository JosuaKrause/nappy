priority: next

# olive-elk — The chalk mark is a new sign, in place of the ring with the X · filed 2026-12-14

**The player's words** (the playtest file is `docs/playtests/2026-12-14-sandy-heron.md`). Of the ring with the X as the resistance's sign sprayed as graffiti, direct quote: "the ring and the x might be confusing as graffiti since we already use it for the task marker. unless that graffiti is only used to guide the player to objectives I would say let's leave it out" (inbox #2273 in sandy-heron). Asked why the chalk mark was drawn differently in the pictures of the signs, and told that a plain upright cross in a ring is a symbol the Anti-Defamation League lists as a hate symbol, direct quote: "let's not use that then. okay so we need to come up with a new chalk mark as well? graffitis we can use multiple versions. the sprout, birds, and eye I like. for the van maybe scale it down a tad" (inbox #2273 in sandy-heron).

**Read as:**
- The ring with the X is given up as the chalk mark of a task, which is what the player's "let's not use that then" answers: the mark of a task has a new drawing, and the game has no ring with an X anywhere.
- The new mark is the paper boat. Asked which of five (F the open hand, withdrawn since a white hand print was the mark of death squads; G the envelope, the agent's pick; H the stroller; I the paper boat; J the door ajar), the player picked the boat, direct quote: "the envelope is funny but I think I'd go with the paperboat. the wiggly line is realistic for her to quickly squiggle to show message received" (inbox #2282 in teal-magpie). It is not one of the graffiti's signs (the entry pebbly-squirrel): the mark of a task and the resistance's sprayed signs stay two different things, which is what the player's first sentence says.
- Touched, the boat has a wavy line under it. Read as: that line is her own quick squiggle that says the message was received, so it is drawn by a quick hand, rougher than the boat. (The assistant's reading, not the player's words.)
- Said to the player with the five: the boat is also the sign of a party in Bangladesh. Their answer does not mention it, and whether it matters to them is open.
- Open: the boat's drawing. Its likenesses are being searched again in the pull request #2279, and the player has not yet said yes to a drawing of the boat; the boat as the sign is picked.
- A chalk mark is still chalk on the ground of an alley (`ContactPoint._draw_chalk()` draws it on the ground, under everything that stands on it; `docs/NARRATIVE.md` says "wall" where the code draws the ground), with a touched look beside it, found by a player who may or may not notice it (`docs/NARRATIVE.md`). Only its drawing changes.

**Context.** Today's mark is `art/props/chalk_mark.svg` and `chalk_mark_touched.svg` (`docs/GRAPHICS.md`), drawn by `ContactPoint._draw_chalk()` on the alley's ground, and the same drawing inked on the thought bubble's paper when she is shown the mark (`HintPictures`, the hint kind `CHALK_MARK`). The boat is being drawn in the pull request #2279 (branch `art-chalk-mark`, not merged). Nothing is in the game before the player's yes to the boat's drawing.

**Items.**
1. [the-new-chalk-mark-everywhere-the-old-one-is-shown.md](the-new-chalk-mark-everywhere-the-old-one-is-shown.md).

**Proposed, not asked for:** the band `next`; that the new mark is a new drawing and not a changed ring (the player's "come up with a new chalk mark" is read as the sign being new); and that the boat goes into the game after the player's yes to its drawing, as the graffiti's signs do, which the player did not say.
