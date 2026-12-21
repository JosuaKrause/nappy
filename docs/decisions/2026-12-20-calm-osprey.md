# calm-osprey — The water rises against the sea wall as a whole · 2026-12-21

calm-osprey's one item, pull request #2516. The player: "the water at the bulkhead doesn't read as splashing against it -- only the white part actually goes up instead of the entirety" (inbox #2484 in tall-goose) and "why is the blue part 0? it should still extend in a voronoi region?" (inbox #2487 in tall-goose).

**Built:** each cell of the water's pattern that touches the wall goes on up its face as one rounded region, the water's blue inside its white outline. A wide cell climbs higher than a narrow one, so the regions swell, sink and slide as the water drifts. The highest reach an eighth of a tile (`SeaWallSplash.REACH`, 4 px), as before, and the stone is unchanged.

**What it overturns:** the record snowy-quail built the splash as the outline's white alone, each column as high as the one texel at its foot was white, "the blue base left off the wall". Its review item asked whether that fringe reads as waves; the words above answer no, so the item is closed with this.

**Read from the player's words, and open to their overturn:** a region's height grows with its cell's width along the wall and is full at 24 px, the cells' own spacing; it is an arch that comes down to the waterline where the outlines meet the wall; the blue is opaque.

**Tried and rejected:**
- Ending a region at the first texel more than half white: regions split in two within one frame wherever an outline rose into the wall's foot. Outlines count gradually as they whiten.
- Reading two more rows of the water to soften that further: about a third fewer sudden changes for three times the reads.

**Known:** about once a second for each 384 px of wall a region parts or joins within one frame, as fast as the water's own cells do there.

**Cost:** about a thousandth of a millisecond a strip, as before; two of three pairs of runs are within noise of main and one run of the branch was slower throughout, for a reason not found. A phone is untried. Evidence: `docs/evidence/calm-osprey-water-rises-2026-12-21/`.
