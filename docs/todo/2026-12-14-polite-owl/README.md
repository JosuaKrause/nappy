priority: next

# polite-owl — A guard posted at a roadblock is drawn over who stands behind him · filed 2026-12-14

**Nobody asked for this; it was found by the trial of the height rule** (the record plaid-puffin, `tools/decisions.sh plaid-puffin`), which is the source. What the player has said of these guards that bears on it, direct quotes: "the second guard is invisible (hidden) until it already charges" (inbox #771 in minty-lemur), of two roadblocks right beside each other in the escape; and, of the two posted guards as drawn, "lgtm" (PLAYTEST-135 9), on pictures without anybody behind them.

**What is wrong.** The guard who stands in front of a roadblock across a street is drawn with the barrier and sorted at the barrier's middle line, while his feet are 46 pixels south of it. So whoever walks between his feet and that line, behind him, is drawn over him: 40 times in 47 minutes of scripted walks, up to 268 of his pixels at once (`docs/evidence/plaid-puffin-height-trial-2026-12-14/pictures/birds-and-guard.png`, third row). He is the danger at that barrier. It breaks the rule the game has, "within a layer, depth is the feet" (`src/world/draw_layer.gd`), and needs neither the height rule nor an answer from the player.

**Items.**
1. [the-posted-guard-sorts-at-his-own-feet.md](the-posted-guard-sorts-at-his-own-feet.md).

**Proposed, not asked for:** the entry itself, and the band `next`.
