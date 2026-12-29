# Ground tiles

For opaque ground tiles, extract fixed atlas cells rather than fitting visible bounding boxes.
Cell edges are part of the texture's placement contract. Generated atlas dimensions need not
divide evenly by the grid: record normalized cells and rounded pixel bounds. Compare opposite
road-line halves assembled as neighbors as well as repeated full tiles; alpha equality alone
cannot reveal shifted markings, unwanted grid borders or a material that changes between variants.
Keep low-contrast ground texture quiet enough for actors and route markings to remain legible.
Rectangular paving needs complete slab joints across tile boundaries as well as inside each tile.
Inspect repeated patches in both axes: center-only seams can merge neighboring rectangles into
larger unintended slabs. Preserve the selected material when completing its boundary joints.

**The ground of the streets, alleys, squares, courtyards, her steps and the parks' paths is modelled**
(`art/illustrated/ground/`; `docs/GRAPHICS.md`, "The modelled ground"), and a change to it is a change to its model, rendered again
with `tools/render-models.sh`. A floor is one opaque picture that repeats without a seam, laid by its place in the city. A curb, a
line, a crossing, a cover and a crack is a picture of its own, clear round itself, and the `atlas-and-ground` crate lays it by px of the street:
no tile holds a floor and its marking together, and none is composed. A new picture needs its size in `rows::ground_kit` and its
line in atlas membership. Check a crack over every floor that can have it, since one pool serves road, sidewalk and alley.

Review the surface in actual generated map layouts, with repeated runs, both street axes, both sidewalks, junction corners and at
least one other street width. Short isolated strips do not expose all repeated joints or corner transitions. Inspect a repeated
floor in both axes for lighting gradients and brightness jumps.

**The tiles below `art/tiles/` are what has no model**: grass, forest, sand, the spoiled ground and the land round the city. Of
these the bake composes the grass and the forest from a base and clumps.
Separate existing grass features from a soft green base and place them sparsely with stable
city-seed variation, keeping grass detail quieter than the actors and route markings.
Validate component IDs and rotations against `assets/ground_tileset.tres` and the ground's choice of
source (`game/crates/city-dressing/src/ground.rs`) rather than inferring their order from filenames. Verify the composed grass atlas itself as well as
its selection logic; a missing component stops the bake, which names it. Crop
grass features to their visible bounds before placing them so their clumps remain whole.
