# polite-owl — The guard posted at a roadblock sorts at his own feet · 2026-12-15

**Nobody asked for this**: the trial of the height rule found it (the record plaid-puffin). Who walked between the posted guard's feet and the barrier's middle line, up to 46 pixels behind him, was drawn over him, 40 times in 47 minutes of scripted walks, and he is the danger at that barrier. The rule it broke is the game's own, "within a layer, depth is the feet" (`src/world/draw_layer.gd`). What the player had said of him: "the second guard is invisible (hidden) until it already charges" (inbox #771 in minty-lemur), and "lgtm" (PLAYTEST-135 9) of the two posted guards as drawn, with nobody behind them.

**What it changes of M196** (the roadblock is end-on on a vertical street and has a guard on each side): "each posted guard sorts at the band's centre rather than his own position", the agent's choice there, left open to overturn because it would have needed nested sorting. An event puts nodes of its own into the street now (`EventInstance.add_beside_it()`), so it does not.

**Built** (#2376), in `src/events/simulation/views/roadblock_look.gd`:
- Each guard still at his post is a node of his own at his own feet (`RoadblockLook.PostedGuard`). The barrier's slices are unchanged, and so is a barrier that runs up the street, where he stands level with its middle.
- The frame he sets off, his node goes and the event's own stands at the same feet, so nothing jumps in what covers him.
- His shadow lies on the shadows' layer, under everybody.
- The glow round the barrier and its guards stands on a node that draws nothing, just before the first of them in the order of the street (`RoadblockLook.RimStand`): behind the event itself it would lie over the guard north of the barrier.

Where he stands, his field, his chase and when he charges are as before. Evidence: `docs/evidence/polite-owl-posted-guard-2026-12-15/`, pictures from a rig and not from a played day, since her own stroller cannot stand in the strip behind his feet.

**Picks, open to the player's overturn.**
- The shadow of the guard who walks off moves to the shadows' layer as well, so that it does not change its layer as he leaves.
- While both guards are posted the glow is the barrier's. When one sets off it passes to him with the glow's own fade-in of 0.3 seconds. The alternative hands the same glow from one holder to the other at the strength it has, for more code in `event_instance.gd`.
