# The ground drawn into each tile's rectangle (curly-marmot W4)

Made from commit a8326c85c19adea657d3d5911bf2d96e2e34bcb0 (the pull request's head is `refs/pull/2470/head`), against
the `main` the pull request branched from (40040b72b0e9f4358693f7b3309807704cbad030). Footprint: 1 file besides this
README.

## `uneven-region.png`

`tests/probes/ground_uneven.gd` lays the ground of a generated city (seed 4242) on the streets the player chose: a road
running up is 44, 40 and 44 px, one running across 48 and 48, the sidewalks' tiles 40 and 36 px. One px of the picture
is one of the world. Left, a junction of two ordinary streets with its zebra crossings; right, the main road's, with its
dotted ones. Above, the regions over a magenta ground: no magenta shows inside them, so no gap; each road has one center
line, in its middle, and the dotted lines run on over the tiles' joints. Below, the same places with every piece's
rectangle outlined in a color of its own. The dark blocks are the lots, which the ground leaves to their buildings.

The dashes of the main road's crossing are 6 px apart inside their picture and 2 px where it repeats, every 32 px: that
is in the picture itself and on today's streets too.

`tests/test_scenery_region.gd` holds that a region on an uneven grid has no gap and lays no floor twice, per pixel, and
`tests/test_scenery_ground.gd` that the ground lays each tile into the rectangle of the map's grid.

## What was held

- **Stills, on today's streets:** `tests/probes/ground_stills.gd` takes a still in a window of 1280x720 at the game's
  zoom, centered on two tiles of every ground source the city lays (the shore's wall and water and the land outside
  included), on days 1 and 12 of seed 4242, 190 stills, and hashes each. Three runs of the new build and one of main are
  the same in all 190; main's second run differs from its first in one still (a place whose content moves between runs).
- **At other window sizes single pixels differ.** The review of the pull request took stills at 1366x768 and 1003x601,
  where one px of the world is no whole number of the window's: 12 of 79 differ from main there, in lines one pixel wide
  that take the texel beside the one main takes, with no seam and no gap. It is a rounding tie: main differs from
  itself the same way when its camera is moved by 0.0005 px.
- **Debug field layer:** the hash of `DebugLayers.open_runs()` over a circle round every seventh walkable tile is the
  same on both builds.

## Cost

`tests/probes/ground_laying.gd` in a window of 1280x720, vsync off, 22 regions, today's streets, three runs of each build
in turn; the lowest of the three is given.

| | main | rectangles |
|---|---|---|
| preparing one region, median | 0.28 ms | 0.44 ms |
| frame, standing still, median | 4.9 ms | 4.4 ms |
| frame, walking, median | 5.6 ms | 5.1 ms |
| frame, walking, 95th percentile | 7.2 ms | 6.4 ms |

In the review's three runs the median of a walk is faster too (4.7 to 4.9 ms against 5.2 to 5.3) and its 95th percentile
is level (6.1 to 6.6 ms against 6.2 to 6.4), so the typical frame is faster and the slow ones are not shown to be.

On the streets the player chose a region is cut into more pieces: over 144 regions of one generated city, headless, the
median region goes from 48 pieces to 128 (the most is 264) and preparing it from 0.41 to 0.62 ms (the longest 0.98 ms).
That is within the residency's 2 ms budget, so a region is not drawn once into one picture and no figure of phone memory
was needed.
