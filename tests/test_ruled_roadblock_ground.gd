extends RefCounted
## `RuledRoadblockGround.tiles_touching()`, the one owner of how far from a roadblock's body she
## touches it: every tile on the map within a tile and a half of its disc, by row and then by
## column. Stood on a drawn street map (`DrawnStreetMap`), the roadblock where a tile's centre is,
## so the tiles a row away from it are at known distances; what the dawn's close by and the
## resistance director make of the tiles is checked by their own suites.

const _MAIN_ROAD := 8
const _BODY_TILE := Vector2i(30, 30)

func run(t: TestRunner) -> void:
	_test_the_reach_is_held_by_named_tiles(t)
	_test_no_tile_off_the_map_is_asked(t)
	_test_the_tiles_come_by_row_and_then_by_column(t)

func _plan_at(map: CityMap, at: Vector2) -> EventPlan:
	return EventPlan.new(Shipped.rows().by_id("roadblock"), at)

## The roadblock's disc is 64px and the reach a tile and a half more, 112px. The body stands on the
## left edge of `_BODY_TILE`, 16px from its centre, so a tile `dx` along the row has its centre
## `32 * dx + 16` px from it: tile 3 along is exactly at the reach, tile 4 along past it. Off the row,
## 2 along and 2 down (102px) is just in, and 3 along and 1 down (116px) just out.
func _test_the_reach_is_held_by_named_tiles(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(_MAIN_ROAD)
	var plan := _plan_at(map, map.tile_to_world(_BODY_TILE) - Vector2(16.0, 0.0))
	var tiles := RuledRoadblockGround.tiles_touching(map, plan)
	t.check(tiles.has(_BODY_TILE + Vector2i(2, 2)),
			"a tile 102px from the body, inside the disc and a tile and a half, is one she touches it from")
	t.check(tiles.has(_BODY_TILE + Vector2i(3, 0)),
			"a tile exactly 112px from the body, at the reach, is one she touches it from")
	t.check(not tiles.has(_BODY_TILE + Vector2i(3, 1)),
			"a tile 116px from the body, just past the reach, is not")
	t.check(not tiles.has(_BODY_TILE + Vector2i(4, 0)),
			"nor is the next tile along the row, 144px out")

## A body at the map's corner has tiles within its reach that are not on the map, and none is asked.
func _test_no_tile_off_the_map_is_asked(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(_MAIN_ROAD)
	var plan := _plan_at(map, map.tile_to_world(Vector2i(1, 1)))
	var tiles := RuledRoadblockGround.tiles_touching(map, plan)
	t.check(tiles.has(Vector2i(0, 0)), "a body beside the map's corner has the corner tile")
	t.check(not tiles.has(Vector2i(-1, 1)) and not tiles.has(Vector2i(1, -1)),
			"and no tile off the map, though one lies within its reach")

func _test_the_tiles_come_by_row_and_then_by_column(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(_MAIN_ROAD)
	var tiles := RuledRoadblockGround.tiles_touching(map, _plan_at(map, map.tile_to_world(_BODY_TILE)))
	var ordered := not tiles.is_empty()
	for i in range(1, tiles.size()):
		var before := tiles[i - 1]
		ordered = ordered and (before.y < tiles[i].y or (before.y == tiles[i].y and before.x < tiles[i].x))
	t.check(ordered, "the tiles come row by row and, in a row, column by column")
