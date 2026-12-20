# curly-marmot — The ground is laid into each tile's rectangle · 2026-12-20

Step W4 of the plan (`docs/todo/2026-12-19-curly-marmot/plan.md`, section 6). The player: "btw you can make the tiles rectangular instead of square" (inbox #2425 in speckled-marmot). Every tile is still 32 by 32 px, so nothing looks different.

## What was built

- **A region of the ground is one node that draws its pieces** (`SceneryRegion`), in place of a tile map with one cell size, which cannot lay tiles of several widths.
- **A floor** is laid by its place in px and cut at the tile's rectangle (`RectCut`), in four parts at most on a tile of 32 px and nine on the player's, so it runs on over a tile's line. **An edge** (a curb, the fence, the sea wall, the main road's dotted lines) is 32 px across, lies flush on its band's line and runs on along it by its place in the world, over a tile's joint. **A middle** is the center line of a road, whole and once, at the road's middle in px: on the seam of a road of two tiles, on the middle tile of a road of three. **A mark** (grass, forest, a crack) lies whole and unscaled on its tile's middle: as floors the grass's clumps would be cut on the player's streets. A corner is plain sidewalk, laid as a floor, and a crosswalk's stripes are a floor. Which of these a picture is, and where it lies on the sheet, is data (`GroundPieces`, `GroundSheet`), and a picture with no row is an error and is not laid.
- The water, the splash at the sea wall, the decals, the debug layers and the regions' bounds ask the grid.

## Measured against main

In the window at 1280 by 720, 22 regions, the minimum of alternating runs:

| | Main | Rectangles |
|---|---|---|
| preparing one region, median | 0.28 ms | 0.44 ms |
| a frame walking, median and 95th percentile | 5.6 and 7.2 ms | 5.1 and 6.4 |

190 stills of days 1 and 12, two places for every kind of ground, the shore and the land outside among them, are main's pixel for pixel at 1280 by 720 and the game's zoom; in one of them main differs from itself between runs. At other window sizes (1366 by 768, 1003 by 601) single pixels differ where a place lies on the half of a pixel, as main's own do when its camera moves by 0.0005 px; there is no seam. The review's own runs: a frame 5.2 to 5.6 ms against 5.7 to 6.1, the 95th percentile of a walk level, 2 draw calls for the ground against 181, the memory level. On the player's streets a region is 128 pieces in the median, 264 at most, against 48 today, and takes 0.62 ms to prepare against 0.41, the longest 0.98, within the 2 ms it has (headless).

## Set aside

- **A region drawn once into one picture**, the plan's way out were drawing too slow: it is not, so the pictures' memory on a phone was not measured.
- **One number for the foot of the wall in the splash's shader:** it changed 55 pixels by one level of one color. The shader is told the row's top and height.

## Chosen where the plan is silent, open to overturn

**Left for step G:** on the player's streets the crosswalk over a street running across starts with a stripe of 2 px at the north curb and ends on one cut to 5, since a floor is laid by its place in the world and that road starts 8 px off the stripes' repeat of 16. Today's streets do not show it.

On the player's streets a cracked paving tile's joints can sit 16 px off its neighbors', since a crack lies on its own tile's middle. Route kerbs lie as their kerbs do; the sea wall and the fence are edges, the grass and the forest outside the city are marks, and the scree and the mountain are floors; the splash is one node a row.

## Evidence

`docs/evidence/ground-in-tile-rectangles-2026-12-20/`: two junctions on the player's streets, with no gap and nothing laid twice.
