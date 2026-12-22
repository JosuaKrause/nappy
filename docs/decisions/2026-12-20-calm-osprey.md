# calm-osprey — The water rises against the sea wall as a whole · 2026-12-21

calm-osprey's one item, pull request #2516. The player: "the water at the bulkhead doesn't read as splashing against it -- only the white part actually goes up instead of the entirety" (inbox #2484 in tall-goose) and "why is the blue part 0? it should still extend in a voronoi region?" (inbox #2487 in tall-goose). Shown clips, they went on, direct quotes: "the shapes should come from the voronoi. if it's hand drawn then we might as well scrap the whole approach" and "wave D is my pick" (inbox #2522); "do Water D alone but at the top at the swell above", "when it reaches the peak", "wet stone is like an afterimage", "the splash is too fast", "it should go highest at the highest points and then become smaller as the points are lower" and "what would look good is if the splash happens when a horizontal line would reach the wall (right now they're fading out)" (inbox #2526).

**Built** (`SeaWallWater`, and the shaders beside it):
- **The edge** is the outline of the pattern's own cells carried on up the wall, blue inside white, lifted and lowered by a slow swell, up to a quarter of a tile (`SeaWallWater.REACH`, 8 px). It is worked out from the cells as they stand without the slide below, so its notches keep their places along the wall while the lines under it move, and a notch does not always sit on a line.
- **Under the edge** the wall shows the water's own running tile, so every line crosses the waterline unchanged.
- **All the water slides toward the wall**, at 5 px a second. The cells only breathed in place before, and 0.3 to 0.5 lines a minute reached 100 px of wall.
- **The splash** starts where a line that lies along the wall arrives, as wide as the stretch that arrives, lasts 1.6 s and stands higher where the edge is higher. It is that place of the pattern swelling out in white, and no drawn shape.
- **The wet stone** keeps the shape the edge had and dries in 2.5 s. The splash leaves none.

**What it overturns:** the record snowy-quail built the splash as the outline's white alone, "the blue base left off the wall". Its review item asked whether that fringe reads as waves; the player's words above answer no.

**Measured**, over 25 s: 57 lines a minute reach 100 px of wall. No tall splash stood over a low edge. The highest splash stands on the highest crest in 10 to 14% of moments (the evidence README's table), since a crest no line reaches has none: the arrival says where, the edge's height only how high.

**Tried and set aside:**
- One arch to each cell, the first build: hand made in its height, and it read as a row of humps.
- White foam growing down from the edge, and a splash on every crest: the player turned to the arrival of a line.
- The pattern squeezed to fit under the edge: lines crossing the waterline went flat and slow there and drew a level seam.
- A splash of 2.4 s: neighbors run into each other. Under 1 s: "too fast".
- For the strips that jumped beside a notch, a finer search up the pattern: the edge falls straight down there, where a cell leans out over a hollow, and the fall moves sideways. A column 2 px wide took its height from its middle and so jumped the whole fall, up to 2.8 px, when the fall passed it. Such a column stands at the mean across it (`height_in()` in `sea_wall_now.gdshader`).

**Picks, open to the player's overturn:** the slide of all the water and its 5 px a second; that the edge does not follow the slide; 1.6 s.

**Known:** a splash begins 0.2 s after its line lands. A tiny cell closing shows a short hook, as in the open water.

**Cost:** about 2.2 thousandths of a millisecond a frame at 60 frames a second, against 0.2 for the strip before and about 8 for the water itself. The record of the edge, the dearest part, is drawn on each tick of a fifth of a second and not on every frame. The shaders compile in the boot's warm pass (`SeaWallSplash.warm_materials()`), since the first sight of the shore stopped the game for about half a second. A phone is untried. Evidence: `docs/evidence/calm-osprey-water-rises-2026-12-21/`.
