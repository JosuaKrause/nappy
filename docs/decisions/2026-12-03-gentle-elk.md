# gentle-elk — The south water's cells at half the size, and a sea wall a tile high between the promenade and the water · 2026-12-03 · not from an entry

The player, playing `main`, asked two things of the south water (inbox #1949 in coral-osprey):
its Voronoi cells about half the size, and a wall about a tile high between the street and the water, which went
"all the way to the street". The note answers the cell size the review item amber-puffin's
settings question asked about. Built on the picks the brief named, each open to the player's
overturn.

## What was built

**The cells.** `SouthWaterTile` draws the lines at 24 world pixels between centroids
(`CELL_SIZE`), half the 48 they were drawn at, and sixteen cells a side (`CELLS`) where it drew
eight, so the tile keeps its 384-texel side, twelve ground cells: a ground cell never straddles
the tile's edge, and the tile costs a frame what it did, since the shader's cost is per texel and
each texel still weighs the nine cells round its own. The pattern repeats every 384 world pixels
as before, now sixteen cells across rather than eight. The line width (1.25 world pixels) and the
swing (0.25 of a cell to either side) are kept: at 24 the outlines are twice as dense and move half
as far in pixels, the same in proportion to a cell, and both still read in the stills and bursts.
"Maybe 2x" is read as 24; a still and a burst at 32 are kept for the player to judge.

**The sea wall.** `art/tiles/bulkhead.svg`, the bulkhead row's tile, is the wall in the
three-quarter view: an opaque tile, the coping at the promenade's level in its rows 0 to 6 and the
wall's face below, 26 rows of three ashlar courses with staggered joints, shaded under the coping
and darkening to the wet at its foot. The water begins on the row south of it, so it never meets
the promenade. A one-tile tile keeps the wall to the bulkhead row, which is outside the map: the
map is untouched, and `tests/test_city_quay.gd` still compares the city's map with the generated
one tile for tile.

**What went with the water under the wall.** The ground drew the water beneath the bulkhead row as
well, so the old tile's transparent foot showed it (`GroundTiles.stands_in_water()`). Nothing
stands in the water any more, so that function, the water surface's `show_behind_parent`, and the
tile test's rule that such a tile is clear along its foot are gone; every ground tile is opaque.

**The transfer.** The bulkhead's illustrated transfer drew the old course of stone, and a default
bake takes a transfer wherever one exists, so kept in `art/` it would have put the old edge back in
every release. It is in
`docs/evidence/archive/rejected-graphics/south-water-wall-bulkhead-2026-12-03/`, and both bakes
draw the wall from its SVG; it is the one whole ground tile on a default bake's page drawn from an
SVG. A transfer of the wall needs a host with an image generator.

**The rail and the lanterns.** Their foot line is the coping's seaward edge, 5.5px into the
bulkhead row (`QuayRail.FOOT_BELOW_EDGE`; it was 19.5px on the old course of stone). The rail's
posts rise about 10px over the promenade's last row in the picture, where walkers' feet are, so
`QuayRail` moves from under the entities into the y-sorted entities, sorted on its foot: a walker
there is drawn behind it. `QuayLantern.ANCHOR_BELOW_EDGE` is the rail's foot plus the 2px its
plinth stands above the picture's bottom, so a lantern still sorts in front of the rail. The rail's
picture is re-cut to 32x18 with its posts' foot 16px down, its geometry otherwise unchanged.

**Where the wall meets the rest.** The bridge's deck and parapets are drawn over the bulkhead row in
the spine's corridor, so the wall runs under the parapet's outer edge with no gap; at the corners
the bulkhead row runs the full width of the map, so the wall carries on under the fence, the grass
and the forest with the rail on it.

## Tried and set aside

- **The rail kept under the entities**, as it was: walkers on the promenade's last row then stood
  over its top rail in the picture.
- **A face a full 32px**, the coping in the bulkhead row and the face carried into the first water
  row by a second tile source: closer to "~one tile" for the face alone, but a new source on the
  tileset and a tile standing in the water again. The coping and the face together are the tile
  the player called a tile high.
- **A transfer edited to the wall by script**, as the earlier foot was cut: the face's stone would
  have had to be drawn, which is generation, not an edit.
- **A thinner line at 24** (1.0 world pixel): the 1.25 still reads at the smaller cell, and the
  player asked only about the cells.

## Picks open to the player's overturn

24 rather than 32 for "maybe 2x"; the line width and swing kept; the wall's look (coping depth,
three courses, the wet foot); the wall drawn from its SVG with no illustrated transfer; the rail
y-sorted.

## How it is held

`tests/test_city_ground_water.gd` builds the real city on seed 4242 and checks the water is on
every resident cell from the wall's foot south outside the bridge's columns, none of it on the
static TileMap, and that every bulkhead cell is the sea wall with no water drawn under it.
`tests/test_city_quay.gd` checks each rail run's foot is in the bulkhead row and that the run is
y-sorted with the entities. `tests/test_visuals.gd` holds every whole ground tile opaque, the wall
included. `tests/test_south_water_tile.gd` holds the tile seamless at its new period.
`tests/test_no_pop_in.gd` and `tests/test_scenery_residency.gd` pass unchanged: the wall is ground
on the chunked TileMap and streams with it. The stills, the review sheet, the cell-size question's
picture and the bursts at 24 and 32 are under
`docs/evidence/coral-osprey-south-water-wall-2026-12-03/`.
