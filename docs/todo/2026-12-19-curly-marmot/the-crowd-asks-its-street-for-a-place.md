# The crowd asks its street for a place along and across

**Step W2 of the plan.** The crowd's code stops multiplying a tile by 32 and asks the grid and its street for a place along and across, and the lint check's list of crowd files is emptied.

**Files:** `src/crowd/lane_mover.gd`, `walker_strategy.gd`, `car_strategy.gd`, `crowd.gd`, `crowd_lanes.gd`, `car_turn.gd`, `car_free_start.gd`, `walker_door_hold.gd`, `lane_strategy.gd`. **Waits for:** nothing. **Ready for it:** the cars driven at her in `tests/test_tuning_fairness.gd` run on roads of 96 and 128 px in tiles of 32, since the crowd refuses an uneven one; this step puts them on the player's streets. **She sees:** nothing.

**What the grid costs a step, and how the lane mover pays it** (measured on the first step's pull request, two cities of about 234 agents): a step asks for a tile about 700 times, nearly all of it in `src/crowd/lane_mover.gd`. A division costs about 100 ns, the static `WorldMap.tile_of()` through the grid 300, `map.world_to_tile()` 257 and `tile_at()` on uneven tiles about 480 (`middle_of()` about 560), five times the division: 700 asks are about 0.27 ms of a step over main's. So **the lane mover holds the px edges of the tile it stands in and asks the grid only when it leaves them**; a walker stays in one tile for about twenty frames. **The check cannot see five lines of the crowd that are a tile's half or far edge across a street, and W2 converts them with the rest:** `edge += float(Tuning.TILE_SIZE)` in `car_strategy.gd`, `low + float(Tuning.TILE_SIZE) - 1.0` twice in `lane_mover.gd`, `room < float(Tuning.TILE_SIZE) * 0.5` in `walker_strategy.gd` and `LANE_TOLERANCE := 32.0` in `walker_door_hold.gd`. Nor can it see `TURN_ROOM_MARGIN` in `car_strategy.gd`, the room a 32 px lane leaves a car, which it keeps when it brakes to turn round: a tile less a car's width, on roads whose lanes are 64 and 48 px wide. **Also this step's** (`tools/decisions.sh golden-lark`): `car_turn.gd:91` and `:295` take the edge of the road as a tile's number times 32, so a quarter turn is not right on the player's widths until they ask the street; `crowd_lanes.gd:98` and `:105` divide a place by 32. The lines that multiply or divide by 32 are the ones `tools/check_tile_arithmetic.py` lists for this step, file by file. **Four lengths were tuned against lanes 32 px apart and are judged here**, against the player's 36 and 40: `CROWD_YIELD_LATERAL` (30 px, `walker_strategy.gd`), `LANE_TOLERANCE` (32, `walker_door_hold.gd`), `GATE_LANE_TOLERANCE` (40, `crowd.gd`) and `Tuning.BUMP_STEP_ASIDE` (one tile, how far a walker she bumps steps over to the other lane; the lint check does not read `tuning.gd`). `WorldMap.tile_of()` (a plain division today, its one entry in the lint check's table) is deleted with the last call. `src/crowd/crowd.gd` already hands `GroundShape.tiles_under()` the map's grid, and `src/world/give_way.gd` and `src/events/simulation/way_on.gd` ask the grid.

**The eight quarter turns on the player's widths**, worked out by hand, which `tests/test_turns.gd` gets with the two lines of `car_turn.gd`. The street up has its road from 688 to 816 and its lanes along 720 and 784, the street across from 632 to 728 and along 656 and 704.

| Driving | Turning | Starts | Ends | Circle |
|---|---|---|---|---|
| down | left | 720, 635.424 | 688, 656 | 32 |
| down | right | 720, 658.99 | 790, 704 | 70 |
| up | right | 784, 724.576 | 816, 704 | 32 |
| up | left | 784, 701.01 | 714, 656 | 70 |
| right | down | 688, 704 | 720, 724.576 | 32 |
| right | up | 714, 704 | 784, 658.99 | 70 |
| left | up | 816, 656 | 784, 635.424 | 32 |
| left | down | 790, 656 | 720, 701.01 | 70 |

**Check:** on the player's widths `test_turns` passes whole and `test_crowd_bodies` fails the crash's two cars alone (step G's); **a crowd step no slower than main's**, the minimum of each of 400 frames over alternating runs, two cities, day 2, about 234 agents (`tests/probes/tile_grid_dawns.gd` prints the step's time); the dawns of several cities equal main's body by body; the lint check; the suites touched. **crowd-traffic** governs the files.
