# The water's body rises against the wall with its white

**What it is:** each Voronoi cell of the water that meets the wall is continued up its face as a region (inbox #2487 in tall-goose, the orchestrator's reading), replacing the one-texel whiteness mapping; the strip over the wall's foot draws the water as the water is (its blue and its lines, drifting with the tile), with a height mapping the builder picks (today's `whiteness * reach` gives the blue none, so it changes or gets a floor), measured and shown in a picture for the player, so the wave reads as water against the wall; a picture of the wall at several moments goes to the player first.

**Where:**
- `src/city/sea_wall_splash.gd`: `SeaWallSplash` (`REACH`, `_strip_for()`, `use_tile()`, the shader's material), a child of the region that lays the wall.
- `assets/shaders/sea_wall_splash.gdshader`: reads the tile's pixel on the first water row below the foot and draws `splash_color` (the line colour) by whiteness only; the blue base is not drawn.
- `src/city/south_water_tile.gd`: `SouthWaterTile` (`BASE_COLOR`, `LINE_COLOR`, `lines_material()`), the tile the water repeats, and `assets/shaders/south_water.gdshader`.
- `src/city/scenery_water.gd`, `src/city/scenery_ground.gd` (the water's cells) and `src/main.gd`'s shader precompile (its doc names the splash's material).
- `art/tiles/bulkhead.svg` (the wall, unchanged), `docs/GRAPHICS.md` ("The sea wall's face takes the water's white up it", rewritten with the code), and the records snowy-quail and gentle-elk.
- Tests: `tests/test_city_ground_water.gd` holds that the splash stands over exactly the sea-wall cells.
