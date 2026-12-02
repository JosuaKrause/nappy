# merry-walrus — Day 10's neighbor start with its walk field kept and the band's open ground read at once: the touch's resistance bucket 33 to 20 ms · 2026-12-02

*(speckled-elk #1811, read as the normal game run natively; the item `place-the-task-in-pieces.md` of the entry, second bullet; the evidence is `docs/evidence/merry-walrus-neighbor-start-2026-12-02/`.)* The neighbor's task on day 10 is placed in the tick that touches its mark, and the part of that tick that does not depend on the start drawn is now kept or cheap.

**The lap** (headless, throwaway timing of `_send_the_neighbor_home()` on main, seeds 4242, 1234, 67; the walk is laid, the units along it drawn, and where they drew any it is laid again from the same start):

| piece | seed 4242 | seed 1234 | seed 67 |
|---|---:|---:|---:|
| the walk field, swept again in each pass | 10.1 ms (two sweeps of 5.0 and 5.1) | 10.7 to 13.2 ms (two) | 5.7 to 9.1 ms (one) |
| the start's draw: the band over the sidewalk list 0.9 to 1.3 ms, `OPEN_TO_IT` of the 1450 to 1565 band tiles 4.9 to 6.4 ms | 5.8 ms | 5.9 to 7.5 ms | 5.1 to 7.7 ms |
| the units drawn along the walk | 13.1 ms (12.6 in pass 0) | 10.0 to 11.4 ms | 1.6 to 2.3 ms |
| the shut ground as dictionaries, once a pass | 0.8 and 0.9 ms | 1.1 and 0.9 ms | 1.3 and 1.1 ms |
| whole | 30.8 to 31.8 ms | 28.4 to 34.9 ms | 14.7 to 22.8 ms |

The dawn already swept the same field once; the draws since had shut 54 to 72 more tiles and opened none.

**The two cuts.** (1) `KeptWalkField` (`src/resistance/`) holds the dawn's sweep and hands it again, or makes it over for the tiles shut since with `WalkFieldRepair` (`src/world/`): a tile keeps its distance while a neighbor one step nearer is left to it, and only tiles whose every such neighbor is shut or lengthened are worked out again, so the answer is the field a second sweep lays, tile for tile (checked against a fresh sweep at each of the three lays on the three seeds, equal every time, and by 240 random cases in the suite). A kept lay costs 0.1 to 1.7 ms against a sweep of 5.5 to 8.4 ms. A tile open again, another door or another day record sweeps afresh. (2) `SpawnSiting.is_open_where_legal()` with `WorldMap.is_clear_today()` answers `OPEN_TO_IT` of a tile `LEGAL_GROUND` has passed from the day's closures, soft seals and bodies alone: 0.11 us a tile against 2.63 us through `allows()` and 1.40 us through `passable()` (one throwaway probe over the 10820 sidewalk tiles of seed 4242).

**Measured** (windowed `--route` walks of day 10, main against the change, two runs a seed, `tools/machine-quiet.py` beside each, load 0.24 to 0.38 a core, `quiet` true for two of twelve; the touch frame is the frame with the largest `resistance` bucket):

| | seed 4242 | seed 1234 | seed 67 |
|---|---:|---:|---:|
| `resistance`, main | 32.7, 32.7 ms | 33.8, 33.8 | 15.8, 16.3 |
| `resistance`, change | 19.8, 19.5 | 21.4, 21.6 | 7.4, 7.6 |
| frame, main | 50.3, 49.6 | 48.7, 49.3 | 31.8, 30.9 |
| frame, change | 36.6, 35.1 | 36.3, 45.0 | 22.4, 22.7 |

The 45.0 ms frame carries a swap wait its bucket does not. Headless, `_send_the_neighbor_home()` whole: 34.7, 28.2 and 19.7 ms on main, 21.9, 20.1 and 9.9 ms on the change. **The dawn's cost is unchanged**: `_ask_ahead_for_the_task_ground()` 24.8, 25.1, 24.7 ms on main and 25.2, 25.5, 25.2 ms on the change.

**Placement kept.** `probes/director_placement_fingerprint.gd` prints the same 2359 lines on main and on the change (27 of them the neighbor's). The run log's `contact`, `roll` and `ahead` lines of the six pairs of windowed runs are the same in five, the neighbor's start included. The sixth (seed 1234, second round) differs in one number of one line, the loose dog's "from 434px in front of her" on main against "433px" on the change (line 178 of the seed-1234 logs, after "step 10 completed" and after the neighbor's start; the `0.0` is a time column that reads 0.0 on every line). It is read as not a placement: a windowed run varies from run to run (of the three windowed runs of the change (this record's two and one review rerun) two gave 433 and one 434, and main's two gave 434), while headless runs of the seed (two on each tree) and the review's headless rerun print identical lines on both trees, and the placement fingerprint is identical on main and the change over five seeds.

**What is left.** The units drawn along the walk, about 12 to 13 ms on seeds 4242 and 1234 (1.6 to 2.3 ms on seed 67), in a touch whose `resistance` bucket is 19.5 to 21.6 ms (7.4 to 7.6 ms on seed 67).

**Rejected or left out.** (0) *Drawing the units along the walk at the dawn*: the walk is only known once the start is drawn from the day's stream, and a unit drawn earlier or elsewhere changes what the draw places. (1) *Reading the band's `OPEN_TO_IT` off the walk field's blocked tiles*: `CityMap.passable()` answers more than the field's blocked tiles, so the read is of the soft seals and the bodies on a tile legal ground has already passed. (2) *Optimizing `passable()` itself*: the hottest question in the game, a change outside this item. (3) *Caching the field across days or on the door alone*: the closures and posts of a day change what a sweep lays, so a kept field stands only under the day record it was laid under. (4) *A diff of the whole blocked set*: the carriageways (about 4000 tiles) are the same for every lay, so only the day's shut ground is compared.

**Not run.** Other seeds and a played campaign (a touch there has the ground its own walk shut); more windowed runs of seed 1234 for the 434/433 line beyond the review's three.
