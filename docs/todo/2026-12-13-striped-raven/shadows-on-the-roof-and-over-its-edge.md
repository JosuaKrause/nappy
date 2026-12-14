# Shadows on the roof, and the part that falls over its edge

**What the player gets** (the entry's reading of their words): every water tank, vent, skylight, access room, duct and chimney on a roof with a shadow lying on the roof to its south and west, a low roof shaded by the taller building beside it, and the piece of a shadow that passes the roof's edge moved vertically by the building's height, which is down the screen, onto the street. The height is the wall as it is drawn, in whole tiles (`Building.wall_tiles()`).

**The cases, each shown before and after:**
1. Equipment in the middle of a roof: the whole shadow lies on it.
2. Equipment near the west edge: the part past the edge lies on the ground beside the building, moved down by the wall's height.
3. Equipment near the south edge: the part past the edge passes in front of the wall and lies on the ground before it, moved down the same.
4. The power station's two chimneys, the tallest things in the city, whose shadows leave the roof by far.
5. A low roof with a taller building to its north or east.

**What has to hold:**
- The fallen part meets the building's own shadow on the ground, and where the two overlap the ground is no darker than one shadow makes it.
- A neighbor's roof in the way catches the fallen part at its own height, or the part stops at that building; nothing is drawn across a wall or a roof as if it were ground.
- The shadow is still: equipment does not move, so it is worked out once with the roof and costs no redraw.
- What lies on the ground is under people, cars and the roofs that cover them (fluffy-elk).

**Proposed, not asked for:**
- The shapes: each kind of equipment's shadow is made once from its own outline, pressed flat along the light, a plain shape where the model is not made yet.
- The length: a thing on a roof casts as long a shadow for its height as the modelled people do (coral-hedgehog).
- The measurement of the draw calls and the frame on a street with many roofs, before and after.
