# amber-plover — The resistance's tags on the walls and posters, four a task, paint over or beneath the paper · 2026-12-14


Step 3 of the signed plan (`docs/todo/2026-12-14-amber-plover/plan.md`, "Tags on walls and posters, paint over or beneath the paper"): the resistance's tags are in the game, on the fronts' blank ground-floor cells and on the sheets that hang there. The wall places that the dawn keeps free of a first sheet (step 4) and the trucks (steps 5 and 6) are not built.

**The player's words.** Graffiti sparingly on buildings and posters later in the game, as a sign of the resistance, maybe only as the player progresses (inbox #2259 in fluffy-finch); and that it progresses as suggested, none at the start and a few tags more for each task done (inbox #2268 in fluffy-finch). How many and where is the signed plan's (the record amber-plover).

**Built.**
- `GraffitiLook` (data), one tag's sign, its pair of colors (`Palette.GRAFFITI_PAIRS`, fill then outline) and its shift along the wall.
- `GraffitiPlaces` (model), the run's list of up to 32 places, made once per city from the cells the walls offer, her door and the run's own `graffiti` stream: sorted, shuffled, kept 12 tiles apart; the first task's four nearest her door, every later task the nearest still free and then three in the shuffle's order. Place `i` wears sign `(i + s) % 3` and pair `(i + p) % 4`, shifted a whole number of pixels from -6 to 6.
- `Graffiti` (model), the one place that says how many stand: `Tuning.GRAFFITI_AFTER_TASKS[n]` after `n` tasks (0 to 32, four a task, the ninth task's count the eighth's), counted at each dawn on the city's `day_dressed`, connected before the walls' own `dress_for`, and held until the next dawn.
- `PosterWalls` offers the cells (`cells_for_tags()`: a poster cell with poster cells on both sides on the same front and no alley ground within `GRAFFITI_ALLEY_CLEARANCE`, 3 tiles, of the wall) and tells each front which tags lie over its sheets and which beneath: beneath a sheet that is torn or that a crew pasted today, over everything else. It writes one `scar` line at a dawn that stands any.
- `Building` draws the tags beneath, the sheets, the tags over, then the door and the fire escape; a tag is two pictures from the `buildings` page, the outline and then the fill, each tinted; a burnt front draws none.
- From the review of the developer's flag `--tasks N` (step 1): its row in `README.md` says that a run sent back to its start before a checkpoint starts again with no task, and its test in `tests/test_main.gd` keeps its one check.

**Measured.** Seed 4242, day 8, the same still a few seconds west of her door: with eight tasks the list's first place wears its sprout over a dawn sheet, with none the wall is clean; 462 draw calls against 464, so a tag adds no draw call. Standing the tags in a city (reading the walls for candidates, making the list, handing it over) took 5 to 11 ms on ten seeds on a busy machine, the list itself about 1 ms; every one of the ten had at least 191 candidates and all 32 places. Evidence: `docs/evidence/amber-plover-tags-on-walls-2026-12-14/`; the probe is `tests/probes/amber_plover_tag_list_cost.gd`.

**Departures from the plan's letter.**
- The 12-tile spacing is `GraffitiPlaces.SPACING` and the 3-tile clearance `PosterWalls.GRAFFITI_ALLEY_CLEARANCE`, not entries in `Tuning`: each is read by one file, and a number exactly one file reads is a constant of that file (the balance skill). The count table, read by two, is in `Tuning`.
- `Graffiti` takes no run seed: only the sprayed truck (step 6) reads it, so step 6 adds it.
- The shift is a whole number of pixels, so a tag's edge stays on the pixel grid.

**Not shown.** The street at one and three tasks and at dusk, a torn sprayed sheet, a crew's sheet over a tag, the tag nearest a chalk mark's alley, one on a shuttered shop's street and a burnt building that holds a place; the suites hold the order of paint and paper, the torn sheet and the crew's sheet.

**Left open.** Whether four a task looks sparing enough is judged by playing, as the record amber-plover says.
