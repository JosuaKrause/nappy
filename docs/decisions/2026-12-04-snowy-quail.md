# snowy-quail — The water splashes up the sea wall · 2026-12-04

**What was asked.** The player's note on the water and the sea wall (inbox #2017 in jolly-bison): the
distance field could allow some overdraw up the wall, white at the highest point (about an eighth of
a tile up), smaller values less high, to emulate waves splashing against the walls.

**What was built.** `SeaWallSplash` (`src/city/sea_wall_splash.gd`) stands, as a child of the TileMap
chunk that lays the wall, over each sea-wall cell with a `SceneryWater` cell directly south of it
(found in `SceneryGround._lay()`: a bulkhead cell whose south neighbour is open water). It draws a
4-pixel strip over the wall's foot with `assets/shaders/sea_wall_splash.gdshader`, which reads the
south water's tile at the first water row below the foot, in the water's own world coordinates,
turns the texel's red into a whiteness between the water's base and its fullest outline, and covers
a strip pixel by how far below `whiteness * 4` it lies. Only the strip's rows run it; the water
below keeps its one textured draw per surface. `SouthWaterTile` gained `side()`, `BASE_COLOR` and
`LINE_COLOR` so the splash and the water agree on what white is. `tests/test_city_ground_water.gd`
holds that the splash stands over exactly the sea-wall cells and none at the bridge's columns.

**Measured.** Four alternated frame-record runs with and without the splash differ by less than
their run-to-run noise (mean about 4.0 to 4.5 ms either way); the figures are in
`docs/evidence/snowy-quail-water-splash-2026-12-05/frame-time.md`.

**Picks, open to the player's overturn.** The mechanism is the builder's own small shader reading
the tile's texels (the water shader itself does not run over the strip); the mapping is linear
(height = whiteness times 4 pixels, an eighth of a tile, the player's "eg"); full white is the
whole 4 pixels, the strip's top pixel fading by its coverage; the splash is the outline white alone
(the water's line colour at its own opacity, 0.85), the blue base left off the wall; the strip reads
the first row of water below the foot for every pixel of its column (one height per column).

**Rejected.** Running the water shader itself over the strip (it would need the nine-cell search
per strip pixel and a second copy of the clock); baking the splash into the wall's tile (the static
ground stays still).

**Not a defect: a strip without its water.** The strip is laid by the chunk that holds the wall row,
and the water row below it can belong to the next chunk, but a strip pixel on screen puts that water
row inside the residency's ring: `SceneryResidency.update()` lays every chunk within `GUARD_MARGIN`
(96 px) of the view whole, before the frame draws. Only a chunk 96 to 256 px off screen can have a
strip without its water, and the strip's picture is right even then, since the shader samples the
water's tile directly and not the water surface. Nothing is to be queued for it.
