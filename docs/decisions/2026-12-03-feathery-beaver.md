# feathery-beaver — The escape's chandeliers and wall lamps are drawn over her wherever she stands · 2026-12-03 · not from an entry

The player (inbox #1970 in the escape's playtest): the lamp in the escape was in front of her only when she was at the top of the room, and should always be on top of her. The wall pattern that inbox #1971 sets puts six wall lamps in each hallway, so the rule covers every lamp at any column.

**What drew behind her.** The hallway chandelier (a rod with three dead bulbs, hung at each hallway's midpoint) was in the y-sorted entity layer, sorting at its foot against her: it was over her only while her feet were north of its foot, which only the top of the room reaches. The wall lamps (`InteriorTile.Kind.WALL_LAMP`) were in the walls' layer (`BUILDINGS`), under the entity layer, so they were never over her.

**What is built.** Both go in `DrawLayer.Layer.OVERHEAD`, the layer over everything standing: the chandelier by its own add in `InteriorScene._add_chandeliers()`, the wall lamp by `InteriorScene._wall_layer()`, a per-tile-kind lookup every wall picture goes through, so a lamp at any column of any part takes it and no walker sort knows of a lamp.

**Tried and rejected.** Keeping the chandelier in the entity layer and moving its sort point: it still sorts against her feet, so some position puts it behind her again. A `z_index` on the sprite: `DrawLayer` is the one place a `z_index` is written.

**What stays.** The doors stay under her, the floor decals lie on the floor, and the windows and every other wall picture stay in the walls' layer. A warning figure (`WARNING`) is under `OVERHEAD`, so a lamp or chandelier is drawn over one it overlaps.

**Checked.** `tests/test_interior.gd`'s `_test_every_chandelier_is_drawn_over_her` asks the canvas, with her above each chandelier's foot and on both floor rows, and on each walkable tile in the four rows below every wall lamp the map stands. The folder `docs/evidence/escape-lamp-over-her-2026-12-04/` has a before and an after still of a hallway.
