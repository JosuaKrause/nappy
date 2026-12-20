# The ground is laid into each tile's rectangle

**Step W4 of the plan.** `SceneryGround`'s regions draw each tile's pictures into the rectangle the grid gives, in place of a tile map with one cell size: a floor is laid by its place in px and cut at the tile's rectangle, drawn in parts (four at most) where the rectangle crosses the picture's own edge; an edge piece is 32 px long along its street and laid on its band's line; a corner and a crossing are rendered once for their bands; a mark of one tile is laid unscaled on its tile's middle (plan, section 6). Not tried: the step measures the time to prepare a region and the frame's time beside main's, and if drawing is too slow a region is drawn once into one picture.

**Files:** `src/city/scenery_ground.gd`, `scenery_water.gd`, `sea_wall_splash.gd`, `south_water_tile.gd`, `city_decals.gd`, `city.gd`, `ground_tiles.gd`, `src/visuals/ground_layers.gd`, `src/dev/debug_layers.gd`. **Waits for:** nothing. **She sees:** nothing.

**Check:** stills before and after are the same pixel for pixel; the time to prepare a region and the frame's time beside main's.
