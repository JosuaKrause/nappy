# feathery-beaver — The escape's hanging chandeliers are drawn over her wherever she stands · 2026-12-03 · not from an entry

The player (inbox #1970 in woolly-gecko): the lamp in the escape was in front of her only when she was at the top of the room, and should always be on top of her. Then, asked about the wall lamps too (inbox #1980 in woolly-gecko): the hanging chandelier should always be in front of her since it hangs from the ceiling, and that does not apply to the wall lamps.

**What drew behind her.** The hallway chandelier (a rod with three dead bulbs, hung at each hallway's midpoint) was in the y-sorted entity layer, sorting at its foot against her: it was over her only while her feet were north of its foot, which only the top of the room reaches.

**What is built.** The chandelier goes in `DrawLayer.Layer.OVERHEAD`, the layer over everything standing, by its own add in `InteriorScene._add_chandeliers()`.

**The wall lamps stay where they were.** `InteriorTile.Kind.WALL_LAMP` stays in the walls' layer (`BUILDINGS`) under her, since it is part of the wall. An earlier pass of this pull request moved them overhead through a per-tile-kind layer lookup, on the orchestrator's amendment after inbox #1971 set six wall lamps per hallway, not on the player's words; inbox #1980 reverses it, and the lookup is gone.

**Where it hangs.** The chandelier hangs one row up and one column west of each hallway's waypoint (`InteriorScene.CHANDELIER_OFFSET`), beside the lift door, so it is clear of the pram and the baby's sleep Zs where she starts each hallway; it draws over whatever it overlaps, her and the pram included, wherever she walks under it.

**Open to the player's overturn: the chandelier covers her cues.** Every escape starts on the top floor at her door and takes her west, under the chandelier (the rubble across the top hallway's east half shuts the other way, and the first flight out of her door is the left one). As she walks under it the chandelier hides the pram and the baby's sleep Zs (`after-hallway-crop.png` shows two of the three Zs behind its shade); the baby's state still shows on the sleepiness bar and the status line. The player asked for the chandelier always in front of her; covering her cues is the orchestrator's pick. The alternative is drawing her cues above the overhead layer. The dev flag `--start-escape <hallway>` puts her at any hallway's waypoint, which is where the stills are taken; in play she enters the other two hallways by their stair doors.

**Tried and rejected.** Keeping the chandelier in the entity layer and moving its sort point: it still sorts against her feet, so some position puts it behind her again. A `z_index` on the sprite: `DrawLayer` is the one place a `z_index` is written.

**What stays.** The doors stay under her, the floor decals lie on the floor, and the windows, the lamps and every other wall picture stay in the walls' layer. A warning figure (`WARNING`) is under `OVERHEAD`, so a chandelier is drawn over one it overlaps.

**Checked.** `tests/test_interior.gd`'s `_test_every_chandelier_is_drawn_over_her_and_a_wall_lamp_under` asks the canvas, with her on both floor rows of each chandelier's hallway and at the top row's wall edge, and on each walkable tile in the four rows below every wall lamp the map stands, where she is over the lamp. The folder `docs/evidence/escape-lamp-over-her-2026-12-04/` has a before and an after still of a hallway.
