extends RefCounted
## `RuledRoadblockGround.tiles_touching()`, the one owner of how far from a roadblock's body she
## touches it: every tile on the map within a tile and a half of its disc, by row and then by
## column. Stood on a drawn street map (`DrawnStreetMap`), the roadblock where a tile's centre is,
## so the tiles a row away from it are at known distances; what the dawn's close by and the
## resistance director make of the tiles is checked by their own suites.

const _MAIN_ROAD := 8
const _BODY_TILE := Vector2i(30, 30)

func run(t: TestRunner) -> void:
	_test_the_reach_is_the_disc_and_a_tile_and_a_half(t)
	_test_the_tiles_come_by_row_and_then_by_column(t)

func _plan_and_map() -> Array:
	var map := DrawnStreetMap.drawn(_MAIN_ROAD)
	var plan := EventPlan.new(Shipped.rows().by_id("roadblock"), map.tile_to_world(_BODY_TILE))
	return [map, plan]

func _test_the_reach_is_the_disc_and_a_tile_and_a_half(t: TestRunner) -> void:
	var made := _plan_and_map()
	var map: CityMap = made[0]
	var plan: EventPlan = made[1]
	var reach := plan.blocking_radius() + Tuning.TILE_SIZE * 1.5
	var last := floori(reach / Tuning.TILE_SIZE)
	var tiles := RuledRoadblockGround.tiles_touching(map, plan)
	t.check(plan.blocking_radius() > 0.0 and tiles.has(_BODY_TILE + Vector2i(last, 0)),
			"the tile along a row as far as the touch reach goes is one she touches it from")
	t.check(not tiles.has(_BODY_TILE + Vector2i(last + 1, 0)),
			"and the next tile out, past the disc and a tile and a half, is not")

func _test_the_tiles_come_by_row_and_then_by_column(t: TestRunner) -> void:
	var made := _plan_and_map()
	var tiles := RuledRoadblockGround.tiles_touching(made[0], made[1])
	var ordered := not tiles.is_empty()
	for i in range(1, tiles.size()):
		var before := tiles[i - 1]
		ordered = ordered and (before.y < tiles[i].y or (before.y == tiles[i].y and before.x < tiles[i].x))
	t.check(ordered, "the tiles come row by row and, in a row, column by column")
