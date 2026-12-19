# The plans for the streets' tiles (curly-marmot), 2026-12-19

**What this is.** The evidence behind the signed plan of the entry curly-marmot (`docs/todo/2026-12-19-curly-marmot/plan.md`): the streets the player chose (sidewalks of 80 px on a street running up and 72 on one running across, roads of 128 and 96) and what they ask of the tiles, the crowd, the noise and the vehicles' places. Two planners planned apart, criticized each other's plan, and one plan was written out of both and signed by the Opus planner with changes. It is a design record: nothing here was built, and no number here is a measurement of the shipped game beyond what each output file says it ran.

**Why.** The plan cites these probes and outputs for its counts and its figures ("Opus probe" and "arithmetic" in it), so the files are kept where a review can read them.

**Where.** Everything was written against main at commit 0c9da89d39c13fa85fde4b8dc93fd28fdda1789b, with the branch of pull request #2416 (lanes and turns, `refs/pull/2416/head`) where a point turned on it. The Opus prototype's patch lays over #2414, #2416 and #2421 as they stood then.

**How.** Godot probes ran through `tools/test.sh`, one at a time; the Python files are arithmetic on the game's own constants and on the cost table. Each `.out.txt` is the output of the file beside it with the same stem.

**Files kept, and why.**
- `design-fable.md`: the Fable planner's plan. `plan-opus.md`: the Opus planner's plan.
- `critique.md`: the merging designer's criticism of both, with where they differ and how each point was decided.
- `sign-opus.md`: the Opus planner's signature, with the changes it asks for (all of them are worked into the plan).
- `fable/`: the Fable planner's probes: the sort of every reader of the tile's size (`sort_reads.py`, `tile_size_reads.txt`), the numbers of the tiles (`numbers.py`), whole cities generated in tiles (`tiles_fable_cities.gd`) and days.
- `opus/`: the Opus planner's probes: cities in px (`o1_cities_in_px.gd`), dawns by hash on main, on the signed counts, on the player's widths and on the prototype (`o2_dawns.gd` and its outputs), the noise at these widths (`noise_tiles.py`), the numbers (`numbers_tiles.py`), the suites run on the player's widths (`suites.out.txt`), the prototype `TileGrid` (`tile_grid.gd`) and the patch that lays it over the readers (`tile_grid_prototype.patch`), and `convert.py`.

**Limits.** The Fable probes count tiles, not px, and say so. The Opus noise figures are arithmetic on the cost table, not a run of the game. The brief of the planners and the planners' progress notes are not kept.

**Footprint:** 29 files.
