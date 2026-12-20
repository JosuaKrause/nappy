# curly-marmot — The crowd asks its street for a place along and across · 2026-12-20

Step W2 of the plan (`docs/todo/2026-12-19-curly-marmot/plan.md`), pull request #2478. The crowd multiplied a tile by 32 in nine files, so it could not walk or drive on the player's streets, whose tiles are 36 to 48 px across. It asks its street and the grid now. On today's streets nobody moves.

## What was built

- **The lane mover holds the tile it stands in and the ground that tile covers**, and asks the grid only for a place outside it. The stretch of lane between two edges of a junction box is held the same way, per axis. It replaces a walker's own cache, which could go stale after a turn on uneven streets.
- **A car's brake, its turns, a walker's curb, the hut in front of him and the car-free start** ask the street for px.
- **A body looks ahead by a length**, the widest street and a tile: 224 px today as before, 320 on the player's streets.
- `WorldMap.tile_of()` is gone, and the list of files still to convert in `tools/check_tile_arithmetic.py` is empty. Four lengths past the map's edge are named there as outside the rule.

## The lengths tuned against lanes 32 px apart keep their values

| Length | What it does | On the player's streets |
|---|---|---|
| `CROWD_YIELD_LATERAL`, 30 px | how near her line a walker must come to make way | more than half of what lies between two lanes (28, 26), less than all of it (56, 52) |
| `LANE_TOLERANCE`, 32 px | how far off his line a hut still holds a walker | the hut is 28 and 26 off |
| `GATE_LANE_TOLERANCE`, 40 px | how far off its line a boom still holds a car | the boom is 32 and 24 off |
| `BUMP_STEP_ASIDE`, 32 px | how far a walker she bumps steps over | past the 19 that clear her, short of the next lane |

`TURN_ROOM_MARGIN` stays at 4 px too. It had been worked out as a tile less a car's width, and what it covers is a brake that comes a frame late and a sweep that is sampled. `tests/test_tuning_fairness.gd` holds each against both widths.

## Measured

- **Same as main:** the place, heading and speed of every agent on 1800 ticks, in two cities on days 2 and 9; 21 dawns of three cities and the crowd's walk in each.
- **No slower:** the crowd's step at its least over 24 alternating runs a side is 3325 µs against main's 3369, and 3345 against 3358 in the second city.
- **On the player's streets** 234 walkers and cars go about for a minute: nobody in a wall, no walker on a road outside a crosswalk, no part of a car off the road, and whoever stands is a car at a junction's line or behind another car.

**Tried and not kept:** the held tile asked by four comparisons written out in place of `Rect2.has_point()`, which was no faster (+0.2% and 0.0%).

## Left, seen with the game's widths switched

| What fails | Why | Whose |
|---|---|---|
| the crash's two cars in `test_crowd_bodies` | they stand on two of three road tiles | G |
| two scene recipes in `test_crowd_field` and `test_crowd_coverage` | drafted on today's map | G |
| 3 checks of `test_car_free_start`, 2 of a hut in `test_crowd_field` | the fixtures place things by tiles of 32 | U |
| a car 109 px past the reach for a second in `test_crowd_field` | a car in a turn is taken off only once it has landed, and turns are longer | U |
| cars outside a held patch in `test_crowd_field`, landings in one direction in `test_crowd_closures_c` | a count one seed decides | U |

A queue on the main road that ends with a car standing in the junction is on main too and is the entry pebbly-gecko.
