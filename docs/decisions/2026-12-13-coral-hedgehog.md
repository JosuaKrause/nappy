# coral-hedgehog — The modelled people and cars cast a long shadow rendered from their models · 2026-12-14

The whole entry, pull request #2229. The player, asked which shadow the modelled pedestrian and car should cast: "Let's try the long ones first", and on the way they fall: "For shadows use a consistent angle. We already have an angle from the buildings roughly. They don't need to match 100% (otherwise building shadows would need to be much longer anyway) but should be same general direction" (both inbox #2205 in sandy-gecko). "First" is read as a trial: the short rendered shadow and the ovals stay open.

**Built.** Every modelled pedestrian and car of the crowd, and the grown-ups who leave a closed park on day 12, cast a long shadow in place of the oval. It is rendered from the figure's own model, falls half its height to the west and half to the south, is as dark as an oval and as a building's shadow, and takes the body's step of the walk. All eight directions are rendered, since a mirrored shadow would fall toward the light: 136 pictures of people and 8 of cars, on one page with the oval. It lies over the ground and under every figure and building. Whoever is not modelled keeps the oval.

**Measured**, on one desktop computer; no phone was measured.
- Draw calls on a crowded street are 282 a frame with either.
- The median of a frame's work is 11.2 to 12.3 ms with the long shadows and 11.3 to 13.1 with the ovals.
- About 330 shadows a second are drawn anew, where almost none were, since a long shadow steps with the walk.
- The shadows' page grows from 0.04 to 0.88 MB in memory and from 1.3 to 61 KB to download.
- The crowd's positions, speeds and views are the same over nine city-days. One value differs: at the first tick of one of them a walker who is held still already faces the way he is headed.

**Rejected:**
- Half-size pictures: blocks of four screen pixels.
- One walk's shadows for both walks: 7 to 63 of about 300 pixels are wrong, and the legs do not match their shadow.
- No darker patch where two shadows overlap, by a shader over a copy of the screen: it works between people and cars, copies the whole screen once a frame, makes the edges hard, and does not help inside a building's shadow. It is shown beside the built one for the player to choose.

**This settles a question of the review item silver-egret**, whether the player wants a picture of its own for each object's shadow where the ovals read wrong, the second of the two ways they named (minty-hedgehog #423): for what is modelled, the player answered it with the words above and with "We can use blender to create the shadows, too" (inbox #2193 in lilac-ibis). The question is gone from that item, and its others stay for the vehicles that keep the ovals. Read as, and open to the player's correction: those vehicles get such a picture when they are modelled too, which is when they are asked about again.

**Open to the player's overturn:** the length above all, the darkness, the darker patch under two people, the mix with the ovals until the rest are modelled, shadows of their own for each walk, and the park's grown-ups.

**Evidence:** `docs/evidence/coral-hedgehog-long-shadows-2026-12-14/`.
