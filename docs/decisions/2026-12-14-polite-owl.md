# polite-owl — The guard posted at a roadblock sorts at his own feet · 2026-12-15

**Nobody asked for this**: the trial of the height rule found it (the record plaid-puffin). Who walked between the posted guard's feet and the barrier's middle line, up to 46 pixels behind him, was drawn over him, 40 times in 47 minutes of scripted walks, and he is the danger at that barrier. The rule it broke is the game's own, "within a layer, depth is the feet" (`src/world/draw_layer.gd`). What the player had said of him: "the second guard is invisible (hidden) until it already charges" (inbox #771 in minty-lemur), and "lgtm" (PLAYTEST-135 9) of the two posted guards as drawn, with nobody behind them.

**What it changes of M196** (the roadblock is end-on on a vertical street and has a guard on each side): "each posted guard sorts at the band's centre rather than his own position", the agent's choice there, left open to overturn because it would have needed nested sorting. An event puts nodes of its own into the street now (`EventInstance.add_beside_it()`), so it does not.

**Built** (#2376), in `src/events/simulation/views/roadblock_look.gd`:
- Each guard still at his post is a node of his own at his own feet (`RoadblockLook.PostedGuard`). The barrier's slices are unchanged, and so is a barrier that runs up the street, where he stands level with its middle.
- The frame he sets off, his node goes and the event's own stands at the same feet. What covers him
  does change on that frame, by a rule decided before: while he warns he is drawn on the warning layer, over every
  figure in the street (`PursuitSpec.is_drawn_over_the_street()`, so that a parked van cannot hide the raised hand;
  inbox #771 in minty-lemur). Whoever stood behind him stays behind him; whoever stood in front of him goes under
  him from the frame he sets off, for the length of his warning, and he sorts with the street again once he charges.
- His shadow lies on the shadows' layer, under everybody.
- The glow is not changed: a roadblock's field has no peak (`FieldSpec.of(0.0, ...)`), so no roadblock ever charges the meter
  and none glows, before or after. The rim a lit band would hold stands behind the barrier's first slice, as it did.

Where he stands, his field, his chase and when he charges are as before. Evidence: `docs/evidence/polite-owl-posted-guard-2026-12-15/`.
Her own stroller can stand in the strip behind the south guard's feet, from 39 pixels south of the barrier's middle line
(the barrier's body reaches 24 from it and hers 14), his feet being at 46, so 7 pixels of the strip are hers, and she is
drawn behind him there. Crowd walkers stand anywhere in it, which is how the fault was met.

**Picks, open to the player's overturn.**
- The shadow of the guard who walks off moves to the shadows' layer as well, so that it does not change its layer as he leaves.
