# gray-badger — The remaining shadows are drawn from the shadow page · 2026-11-30

*(velvet-marten #700: shadows are to be pictures on an atlas page of their own, baked at build time;
tiny-lark #931: the frame record is enough.)* The rest of plaid-chipmunk's ask, after her, the pram and
the crowd moved onto the page (`tools/decisions.sh plaid-chipmunk`). One branch,
`feature-gray-badger-remaining-shadows`.

**What is built.** Every shadow that is a level oval is cast to a `GroundShadow` child of its object,
drawn from the one baked disc on the shadow layer:

- **A prop** (`Prop`: park trees, street trees, the swing frame's two A-frame ovals, a post, sacks and
  their pile), **a signal head** (`TrafficLight`), **a cordon officer** (`CordonOfficer`) and **a
  closure's cause lying across the screen** (`ClosureMarker`) each build one node in `_ready()` and cast
  it once; their ovals are `GroundShape.shadow_ovals()` and `paired_shadow_ovals()`, the same rectangles
  the polygons were made from.
- **An event** builds one node on its own canvas (`EventLook.stand_its_shadow()`, through
  `EventDrawer.shadow_under()`) and casts what a draw puts down between `begin_cast()` and
  `end_cast()` of `GroundShadow`: the row's body shadow (`EventLook.shadow_ovals()`: one oval per
  solid piece whose shape is a point, a vehicle's wheel pairs through `EventVehicleLook`'s override) and
  the point shadows the looks put down besides (the dog a walker leads, a guard beside his hut, the
  victim of the van, a bird's shrinking shadow). The cast is lifted by the bob the draw's own transform
  lifts everything else by, so each oval lands where the polygon was filled. A shadow that is no oval
  (`EventLook.shadow_polygons()`) and any drawing on another node of the look's own (a slice, the
  roadblock's band and far guard) stays a filled polygon.
- `--polygon-shadows` draws all of them the old way, one switch on one build: `main` hands it to the
  sitting's library (`AtlasLibrary.use_polygon_shadows()`), and `GroundShadow.under()` answers no node
  while it is set. Her, the pram and the crowd read it from the library too, so the three plumbing
  paths the first entry added (`Stroller`, `Crowd` and `SimulationBuilder` each handed the flag) are
  gone.
- `GroundShape.draw_shadow()` and `Sprites.draw_shadow()` are deleted: nothing calls them, and an object
  that fills a polygon fills `GroundShape.shadow_outline()` itself.

**Measured** (`docs/evidence/gray-badger-remaining-shadows-2026-11-30/`, desktop native, one seed and
walk per scene, before and after alternated, a busy machine): a park scene falls from 402 to 383 draw
calls at the median (4.7 percent) and its primitives from 3904 to 3614; an arterial walk from 395 to 391.
The frame time is equal within noise. The node count is the cost: 272 new nodes (188 props, 45 signal
heads, 39 events) on the 1598 of main's tree in the park scene, which the render-object count shows as
ten more.

**Rejected.** A picture of a capsule or a rectangle on the page: both are turned to any axis (a
capsule's length and a rectangle's corners follow the street or the car's heading), so one picture would
be stretched and rotated, and the barriers and the lying causes are few on screen. They stay polygons.
A node per prop was measured, as the entry asked, and kept: 188 props cost 188 nodes and no frame time
that shows, and the draw calls they save are the point of the entry. Keeping the props' polygons was the
plainer alternative.

**Picks, open to the player's overturn.** (1) A walking figure's shadow still rises and falls with its
bob, exactly as the polygon did (the crowd's does not; see plaid-chipmunk): the cast adds the draw's
lift back so the two ways read the same on one build, and a shadow that stays on the ground is the
alternative. (2) The shadows of a slice, the band and the far guard of a roadblock stay polygons, since
they are not on the event's own canvas. (3) The switch moved from three plumbed setters to the library, so
a rig that hands a node a library of its own hands it the switch with it.
