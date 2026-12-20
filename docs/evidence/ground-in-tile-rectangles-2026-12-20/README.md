# The ground drawn into each tile's rectangle (curly-marmot W4)

Made from commit 53a4c97ec33393c5b9a47c2f4d7f85b639112da8 (the pull request's head is `refs/pull/N/head`; the later
commits only merge `main`), against the `main` it branched from (40040b72b). Footprint: 1 file besides this README.

## `uneven-region.png`

`tests/probes/ground_uneven.gd` lays a region on the uneven lattice of the tests (`tests/uneven_map.gd`: columns of 32
to 44 px, rows of 32 to 48 px), every kind of ground in it (floors, kerbs on four sides, centre lines, crossings,
cracks). Left, the real region over a magenta ground: no magenta shows inside it, so no gap. Right, the same tiles with
every piece's rectangle outlined in its own colour: the pieces tile the region, a crack's rectangle lying over its floor
being the only overlap. `tests/test_scenery_region.gd` holds both facts per pixel.

## What was held

- **Stills:** `tests/probes/ground_stills.gd` takes a 1280x720 still centred on two tiles of every ground source the
  city lays (including the shore's wall and water and the land outside), on days 1 and 12 of seed 4242, 190 stills, and
  hashes each. Main's two runs differ from each other in two stills (a place whose content moves between runs); the new
  build's pictures equal one of main's runs in all 190. A first version of the sea wall's splash shader (one `foot`
  uniform) changed 55 pixels by one level in one channel on the shore stills; telling the shader the row's top and height
  instead makes them identical.
- **Debug field layer:** the hash of `DebugLayers.open_runs()` over a circle round every seventh walkable tile is the
  same on both builds.

## Cost (window, 1280x720, vsync off, 22 regions, alternating runs of the two builds, minimum of the runs)

| | main | rectangles |
|---|---|---|
| preparing one region, median | 0.28 ms | 0.42 ms |
| frame, standing still, median | 4.7 ms | 3.5 to 4.1 ms |
| frame, walking, median / 95th percentile | 5.2 / 6.1 ms | 4.3 / 5.6 ms |

A region is a little slower to prepare, within the residency's 2 ms budget, and every frame is faster, so the region is
not drawn once into one picture and no figure of phone memory was needed.
