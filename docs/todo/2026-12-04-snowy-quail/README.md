priority: next

# snowy-quail — The water splashes up the sea wall · filed 2026-12-04

**Where it comes from.** The player's note #2017, in the playtest [jolly-bison](../../playtests/2026-12-04-jolly-bison.md):

> "one thing about the water and the boardwalk wall. the sdf could allow some overdraw up the wall. white should be allowed at the highest point (eg 1/8 of a tile up) and then smaller numbers go less high up. that way we could emulate waves splashing against the walls"

**Read as:** the water draws a little way up the sea wall's face (the boardwalk wall) from the waterline. Where the water's whiteness at the wall's foot is full, it reaches the highest, about an eighth of a tile (4 of the tile's 32 world pixels); dimmer values reach proportionally less high. As the outlines drift, the white flickers up and down the wall like waves splashing against it. The band `next` is the filer's proposal: the player named none. **How the height maps from the value, and the exact maximum, are open**: the eighth is the player's "eg", and a builder's pick is named in the pull request as open to the player's overturn.

**What is true now.** The south water is `assets/shaders/south_water.gdshader`, a blue base crossed by white outlines between drifting Voronoi centroids; each pixel's whiteness is its distance to the nearest Voronoi edge (the "sdf"), run through a smoothstep of the outline's width. `SouthWaterTile` (`src/city/south_water_tile.gd`) draws it into one live repeating square tile (sixteen cells of 24 world pixels, a texel a world pixel), and each `SceneryWater` surface repeats that tile over its cells on its own canvas, in world coordinates, starting on the row south of the sea wall, at the wall's foot. The sea wall is `art/tiles/bulkhead.svg`, an opaque static ground tile in the three-quarter view: the coping in its rows 0 to 6 and the wall's face below, three courses of ashlar darkening to the wet at its foot. It is baked into the static ground (the TileSet and the composed sheet), which the water's canvas is absent from, so nothing the water draws reaches the wall today.

**What it collides with.**

- **The wall is static and drawn below the water.** The water starts on the row south of the wall, so the splash is drawn above the wall's foot, on the wall's own row: it needs a strip of its own over the last pixels of the wall's face (up to the maximum height), drawn after the static ground, not baked into it. The static ground stays still (docs/GRAPHICS.md), and the wall's picture is not changed to hold the splash.
- **The tile repeats.** The strip takes its value from the same tile and the same world coordinates as the water below it, so the splash is the water's own lines carried up the wall and never meets a seam of its own; the wall row's cells and the water row's cells at one column read one texel column of the tile.
- **The per-frame cost.** docs/GRAPHICS.md states the water's cost: one textured draw per surface plus the shader over the tile's 384×384 texels a frame, whatever the screen's size, because only the tile runs the shader (the shader run over every water pixel costs about twenty-five times a flat fill on the desktop, which a phone's renderer cannot be trusted to pay: the record amber-puffin). The splash does not run the shader over its own pixels; it reads the tile's texels, and its few rows of pixels along the wall add a textured draw at most.
- **The pause.** The tile's clock is the city clock, which pauses with gameplay, and the splash reads the tile, so it holds still with the water.
- **The coping, the rail and the lanterns.** The splash stays on the wall's face below the coping (rows 0 to 6 are the promenade's level) and stays under the guard rail and lanterns standing on the coping (`QuayRail`, `QuayLantern`), which it never covers.

**Proposed, not asked for:** the mechanism is the filer's reading. The player named the sdf, a height of about an eighth of a tile for full white, and less for smaller numbers; a strip drawn above the wall's foot from the tile's texels is the filer's plain way to do it, open to the player's overturn.

**Open for whoever picks it up.** Whether the splash is the outline's white alone, or takes the water's blue base too, is open: the note says "white", so the first reading is the white alone, with the base left off the wall.
