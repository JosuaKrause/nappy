# Days run on tiles that are not square

**Step U of the plan.** The tiles of the streets are about to be 36 to 48 px across their width, and every step before the flip (W1 to W4, E2, S, C) is held by tests that read code, a few hand-built maps and the walks of `world_map.gd`. Each review of step W1 found more places that still take a tile for 32 px, in a form no check reads: a half, a difference, a name of its own. Reading the code for patterns does not end that, and each round buys one more name on a list. What ends it is running the game on tiles that are not 32 px, before the streets change, so that what stands, where she can walk and what the seals leave open are asked of the running game and not of the code's text. The list of places known so far (W2's five lines of the crowd, W3's `DOOR_REACH`, `DOOR_OVER_FRONTAGE`, `_path_half_width` of `walk_siting.gd` and `_way_across_reach_bound()` of `event_def.gd`, S's `_band_offset_of()`) is what reading found; this step is what finds the rest.

**She sees:** nothing. The streets change at the flip G, and what the player gets from this step is that they change without a thing standing in a wall or on a road.

**What is run.** Dawns planned and days walked on the tests' uneven lattice, the one `Lattices.the_players_streets()` (step W3) makes, whose tiles have the sides of the plan's sizes (36, 40, 44 and 48 px across a street's width, 32 px along it), over several seeds and several days of each act; the walk is the one `tests/probes/tile_grid_dawns.gd` makes, and a run that ends in a failed check names its seed and day.

**What is asked of the running game**, each as a count of the places that fail, which is zero:
- Everything that stands stands on its own kind of tile: a body of the day, a mast and a tree stand on a tile of the kind their row asks for, and none on a building or outside the map.
- Nothing overlaps a wall: no body's footprint crosses a building or a region wall.
- Every route end is reached: each day's routes reach every end they were planned to, on a way she can walk.
- Every seal closes what it closes: a hard seal leaves no gap of 28 px or more across its street, and a soft seal takes the sidewalks and leaves the roadway.
- Nobody in the crowd walks in a wall or on the roadway: over a run of the crowd on the street, no walker's feet are on a building or in a lane of cars, and no car's footprint is in a wall.

**Waits for:** W2, W3, W4, E2, S and C, every step that changes what a street is asked, so that it is the last before G and asks the game G will change. G waits for it. **Files:** a probe or a suite beside `tests/probes/tile_grid_dawns.gd` and the suites of the generator, in the way **writing-tests** says (a sweep that asserts an exact guarantee of every generated city is a test of the generator, a measurement across cities is a probe); a fix a failure asks for goes in the file that is wrong, in the pull request of this step. **city**, **events**, **crowd-traffic** and **writing-tests** govern the files.

**Whose decision this is.** The orchestrating session's, taken after the third review of the pull request of step W1; it is not the player's words. The player asked for the streets' sizes (inbox #2427 in speckled-marmot) and said nothing about how the game is shown to hold them, so the step is open to the player's overturn.
