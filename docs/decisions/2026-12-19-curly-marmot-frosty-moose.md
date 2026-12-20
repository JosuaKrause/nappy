# curly-marmot — The ground is laid into each tile's rectangle · 2026-12-20

Step W4 of the plan (`docs/todo/2026-12-19-curly-marmot/plan.md`, section 6). The player: "btw you can make the tiles rectangular instead of square" (inbox #2425 in speckled-marmot). Every tile is still 32 by 32 px, so nothing looks different.

## What was built

- **A region of the ground is one node that draws its pieces** (`SceneryRegion`), in place of a tile map with one cell size, which cannot lay tiles of several widths.
- **A floor** is laid by its place in px and cut at the tile's rectangle, in four parts at most (`RectCut`), so it runs on over a tile's line. **An edge** is 32 px long and lies flush on its band's line. **A mark** lies unscaled on its tile's middle. Corners and crossings are the one picture each. Which of these a picture is, and where it lies on the sheet, is data (`GroundPieces`, `GroundSheet`).
- The water, the splash at the sea wall, the decals, the debug layers and the regions' bounds ask the grid.

## Measured against main

In the window at 1280 by 720, 22 regions, the minimum of alternating runs:

| | Main | Rectangles |
|---|---|---|
| preparing one region, median | 0.28 ms | 0.42 ms |
| a frame standing still, median | 4.7 ms | 3.5 to 4.1 |
| a frame walking, median and 95th percentile | 5.2 and 6.1 ms | 4.3 and 5.6 |

190 stills of days 1 and 12, two places for every kind of ground, the shore and the land outside among them, are main's pixel for pixel; in two of them main differs from itself between runs.

## Set aside

- **A region drawn once into one picture**, the plan's way out were drawing too slow: it is not, so the pictures' memory on a phone was not measured.
- **One number for the foot of the wall in the splash's shader:** it changed 55 pixels by one level of one color. The shader is told the row's top and height.

## Chosen where the plan is silent, open to overturn

Route kerbs lie as their kerbs do; the bulkhead and the land outside the city are floors; the splash is one node a row.

## Evidence

`docs/evidence/ground-in-tile-rectangles-2026-12-20/`: a region on the tests' uneven lattice, with no gap and nothing laid twice.
