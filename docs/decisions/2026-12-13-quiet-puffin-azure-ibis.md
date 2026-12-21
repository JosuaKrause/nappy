# quiet-puffin — The modelled robber takes the place of the drawn one, the thief with the bag too · 2026-12-15

The robber's part of the item "The people who chase her run". The player's yes to him: "robber looks good now" (inbox #2249 in busy-magpie), after the corrections of the record quiet-puffin-sandy-dolphin.

**Built** (#2380). Everybody the game drew with the robber's pictures is the modelled man: the one who waits in an alley, the man at a chalk mark, the one at the roadblock of day 13's task, the one a task sends at her, the thief with the red handbag, and their badges. The 37 drawings are deleted. `ModelledFigure` takes him as one more set of data, and `PursuerLook` draws him and the policeman by one path.

**The west is the east mirrored**, for every pose but the run with the bag, which has all eight directions. The player had warned that "with the blender approach mirroring images might not work anymore" (inbox #2222 in sandy-ibis), so the west was rendered as well and compared: no color is further than 12 of 255 from its mirrored counterpart, and the script stops over 24. His long shadow is never mirrored. The events' page grows from 7.7 to 9.3 MiB, where all eight ways would have made it 10.1, and the shadows' page from 2.4 to 4.3; loading both takes about 5 ms more at startup on one busy computer. No phone, no browser and no frame time was measured.

**What it showed.** In two scenes with the alley's robber the run logs before and after hold the same lines at the same times: he notices, warns, charges, catches and gives up when he did.

**The policeman moved too, a fault of the record quiet-puffin-plaid-ferret.** A man takes his first step on the tick he is made, before he is drawn, about 4 px, and the rule that keeps his long shadow out of her view had no room for it. The robber a task sends would have shown some of it on his first frame from 23 of 48 directions; with the room his picture has, from none ("I don't want any pop in", olive-hedgehog). On open ground the sent robber starts up to 28 px further out, 0.21 s of his run; the policeman a torn poster sends up to 11; the thief and the policeman behind him from 2 nearer to 11 further. On the streets of 6 seeds 150 torn posters send a policeman as before, 104 from where they did, 44 about 7 px further out, and 2 that come another way, 39 and 142 px further from her. The robber who waits in an alley stands where he stood, and the box that keeps the man at a chalk mark out of her view when a mark moves covers his long shadow now.

**Picks, open to the player's overturn.**
- His arm comes out only in the last 38 px before her, as the policeman's does, and he has her at 26: about a tenth of a second. The drawn one had it out through the whole chase.
- He walks off with his arms down, at the fast walk the player picked (inbox #2241 in dappled-kestrel).
- The badge of the alley's robber is his front turned a little aside, since the arm cannot be read from straight in front.
- When his warning may start still goes by the drawn picture's size, 26 by 44, so that it starts when it did.

**Seen, and the player's to judge** (the review item quiet-puffin-plush-dolphin): that the bag shows less than the drawn one's did, red against the dark coat and clamped under his arm; and whether he is threat enough.

On the streets of 14 seeds and 8 days the review counted the robber a task sends at 126 places: nobody is lost (the same 5 places, all on day 9, have no start before or after), 55 start where they did and the rest 6 to 19 px further from her, 0.15 s at most.

**Found on the way.** The tip of the arrow over the cyclist's head is in view on their first frame from 15 of 48 directions; they are no part of this, and have the entry lilac-goose.

**Evidence:** `docs/evidence/quiet-puffin-robber-in-game-2026-12-15/`.
