# striped-raven — Shadows lie on the roofs, and what passes an edge is moved down by the building's height · 2026-12-14

The whole entry "Shadows lie on the roofs, and fall over their edge". The player's words (inbox #2215 in woolly-lemur), direct quote: "also shadows *on* the roof need to be drawn and if they go over the side of the roof that part of the image needs to be moved vertically by the height of the building".

**Built** (#2226). Each thing on a roof casts its own picture's outline, pressed flat to the south-west, 0.65 px each way for each px of its height, as dark as the buildings' shadows. What passes the roof's edge is moved down by the wall's drawn height onto the street, or by the difference of the two walls onto a lower roof; a taller building stops it. A taller building shades one tile of a lower roof beside it. Where shadows overlap, on a roof or on the street, it is as dark as one. A roof's shadow is worked out once, with the roof, and goes with it.

**Measured.** In three cities (seeds 4242, 77 and 901) everything that falls from an ordinary roof lies inside the one tile of street the building itself shades, so on the street only the far ends of the power station's two chimneys show. About four more draw calls on 270 where the most things on roofs are in view; 0.1 to 0.2 ms for a roof at the median and 3.4 ms at worst, once. The time of a frame was not judged, since the machine was busy with renders.

**Not met in play:** a thing at a roof's west edge, since the game keeps a roof's outermost column free; and a shadow falling onto a lower roof or stopped by a taller building, neither of which the three cities had. The pictures of the first two were staged, and the third is held by a test alone.

**Rejected:**
- A translucent picture for each thing: two that overlap are darker than one, and it cannot be cut at an edge.
- Each thing drawing its own shadow: no other roof and no street could catch it.
- The falling part sliding further along the light as it falls: the player's word is vertically, and a building's own shadow is one tile at any height.

**Open to the player's overturn:** the length; that things count as 8 px deep, so that a cabinet's shadow shows at its west side; one tile on a lower roof at any difference of height; that a shadow runs on over a front the next roof covers; that the pieces of a roof round a courtyard are one roof; and that what falls from an ordinary roof stays hidden in the building's own shadow.

**Evidence:** `docs/evidence/striped-raven-roof-shadows-2026-12-14/`.
