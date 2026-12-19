extends RefCounted
## `StreetLayout.lay()`, the streets painted on a map: which tiles are road, crossing or sidewalk where the streets
## running up the screen and those running across are not alike, so a reader that asks the other direction's section
## (its road, its start, its end) paints the wrong tile. A full-size map of nothing but its streets
## (`tests/fixtures/street_map.gd`) on two lattices, one whose streets up are seven wide and across six and one the
## other way round (blocks of eight, sidewalks of two); the expected tiles are counted out by hand from them.

const StreetMap := preload("res://tests/fixtures/street_map.gd")

func run(t: TestRunner) -> void:
	_test_a_road_row_of_the_streets_across_is_the_roads_own_width(t)
	_test_the_spines_exits_keep_the_crossing_of_the_spines_own_columns(t)

## Streets across six wide (road at offsets 2 and 3 of y = 14, 28 ...) on blocks eight tiles wide: at x = 10, in the first
## block's columns, y = 18 is the sidewalk past the road of the street at y = 14 and y = 16 its road. With the streets
## across seven wide (road at offsets 2 to 4 of y = 15, 30 ...), y = 19 is the street's third road row where the streets
## up, six wide, have only two.
func _test_a_road_row_of_the_streets_across_is_the_roads_own_width(t: TestRunner) -> void:
	var six_across := StreetMap.full(StreetMap.MAIN_ROAD, [], Lattices.seven_up_six_across(8, 2))
	t.check(six_across.tile_at(Vector2i(10, 16)) == GameEnums.TileType.ROAD, "the road of a street six wide is road at y = 16")
	t.check(six_across.tile_at(Vector2i(10, 18)) == GameEnums.TileType.SIDEWALK,
			"and its sidewalk, the road of a street seven wide, is sidewalk at y = 18")
	var seven_across := StreetMap.full(StreetMap.MAIN_ROAD, [], StreetLattice.new(8, 2, 3, 2))
	t.check(seven_across.tile_at(Vector2i(10, 19)) == GameEnums.TileType.ROAD,
			"the third road row of a street seven wide is road at y = 19")
	t.check(seven_across.tile_at(Vector2i(10, 21)) == GameEnums.TileType.SIDEWALK, "and the row past its road is sidewalk")

## The tunnel at the top and the bridge at the bottom keep the crossing of the spine's own columns and the border seals
## the crossings of every other street. The spine is street 5 up (the map's default): x = 75 to 81 where the streets up
## are seven wide, road at 77 to 79, x = 70 to 75 where they are six, road at 72 and 73; the other streets' crossings
## on the border rows (y = 0 and the last row) are sidewalk.
func _test_the_spines_exits_keep_the_crossing_of_the_spines_own_columns(t: TestRunner) -> void:
	var seven_up := StreetMap.full(StreetMap.MAIN_ROAD, [], Lattices.seven_up_six_across(8, 2))
	var south := seven_up.size_in_tiles().y - 1
	for y: int in [0, south]:
		t.check(seven_up.tile_at(Vector2i(78, y)) == GameEnums.TileType.CROSSING,
				"the spine's crossing at y = %d stays where its streets are seven wide" % y)
		t.check(seven_up.tile_at(Vector2i(63, y)) == GameEnums.TileType.SIDEWALK,
				"the crossing of another street at y = %d is sealed" % y)
	var six_up := StreetMap.full(StreetMap.MAIN_ROAD, [], StreetLattice.new(8, 2, 3, 2))
	t.check(six_up.tile_at(Vector2i(72, 0)) == GameEnums.TileType.CROSSING,
			"the spine's crossing stays where its streets are six wide")
	t.check(six_up.tile_at(Vector2i(60, 0)) == GameEnums.TileType.SIDEWALK, "and another street's is sealed")
