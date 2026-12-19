extends RefCounted
## `GroundTiles`, which ground picture a tile of the city shows, on streets that are not alike: the
## picture at a sidewalk's curb and at the road's middle lines is chosen by the street the tile is in,
## so on a lattice whose streets are seven tiles wide up the screen and six across it a reader that
## asks the other direction's lanes picks the wrong tile. A bare map with a street laid along each
## direction is all it needs.

const DAY := 1

func run(t: TestRunner) -> void:
	_test_the_curb_and_the_middle_lines_are_those_of_the_street_the_tile_is_in(t)
	_test_a_crossing_of_the_main_road_is_drawn_for_the_street_it_crosses(t)

func _test_the_curb_and_the_middle_lines_are_those_of_the_street_the_tile_is_in(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var map := CityMap.new(lattice)
	# The second street of each direction, past the first block, where the two directions' periods differ as well
	# as their widths; one tile's length of each in the middle of a block, so neither stands in a junction.
	var up := lattice.up()
	var across := lattice.across()
	var left := up.start_of(1)
	var top := across.start_of(1)
	var beside := lattice.block_rect(Vector2i.ONE).get_center()
	for offset in up.width():
		map.set_tile(Vector2i(left + offset, beside.y), GameEnums.TileType.ROAD if up.is_road(offset)
				else GameEnums.TileType.SIDEWALK)
	for offset in across.width():
		map.set_tile(Vector2i(beside.x, top + offset), GameEnums.TileType.ROAD if across.is_road(offset)
				else GameEnums.TileType.SIDEWALK)
	var curbs_up := up.curb_lanes()
	var curbs_across := across.curb_lanes()
	t.check(GroundTiles.source_for(map, Vector2i(left + curbs_up[0], beside.y), DAY) == GroundTiles.SIDEWALK_KERB_E
			and GroundTiles.source_for(map, Vector2i(left + curbs_up[1], beside.y), DAY) == GroundTiles.SIDEWALK_KERB_W,
			"a street running up has its curbs at offsets %s and the pictures face the road" % [curbs_up])
	t.check(GroundTiles.source_for(map, Vector2i(beside.x, top + curbs_across[0]), DAY) == GroundTiles.SIDEWALK_KERB_S
			and GroundTiles.source_for(map, Vector2i(beside.x, top + curbs_across[1]), DAY) == GroundTiles.SIDEWALK_KERB_N,
			"and one running across has its own, at offsets %s" % [curbs_across])
	var lanes_up := up.road_lanes()
	var lanes_across := across.road_lanes()
	t.check(GroundTiles.source_for(map, Vector2i(left + lanes_up[0], beside.y), DAY) == GroundTiles.ROAD_LINE_E
			and GroundTiles.source_for(map, Vector2i(left + lanes_up[1], beside.y), DAY) == GroundTiles.ROAD_LINE_W,
			"the middle line of a street running up lies on its own two road lanes %s" % [lanes_up])
	t.check(GroundTiles.source_for(map, Vector2i(beside.x, top + lanes_across[0]), DAY) == GroundTiles.ROAD_LINE_S
			and GroundTiles.source_for(map, Vector2i(beside.x, top + lanes_across[1]), DAY) == GroundTiles.ROAD_LINE_N,
			"and that of one running across on its own %s" % [lanes_across])

## The dotted lines of a crossing on the main road (`CROSSING_MAIN_*`), on a hand-drawn map whose main road is the street
## running up at x = 15 to 21 (sidewalk 15 and 16, road 17 to 19, sidewalk 20 and 21) crossed by the street across at
## y = 14 to 19 (sidewalk 14 and 15, road 16 and 17, sidewalk 18 and 19): the crossing tiles of its junction, set by hand.
## The side of the carriageway a tile stands on is counted in the street it crosses, and the spine's last tiles
## before the tunnel are the road, not a crossing.
func _test_a_crossing_of_the_main_road_is_drawn_for_the_street_it_crosses(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.seven_up_six_across(8, 2))
	map.lay_main_road(1)
	var expected := {
		Vector2i(18, 14): GroundTiles.CROSSING_MAIN_N, Vector2i(18, 19): GroundTiles.CROSSING_MAIN_S,
		Vector2i(15, 16): GroundTiles.CROSSING_MAIN_W, Vector2i(21, 17): GroundTiles.CROSSING_MAIN_E,
	}
	for tile: Vector2i in expected:
		map.set_tile(tile, GameEnums.TileType.CROSSING)
		t.check(GroundTiles.source_for(map, tile, DAY) == expected[tile],
				"the main road's crossing at %s is %d (it is %d)" % [tile, expected[tile], GroundTiles.source_for(map, tile, DAY)])
	map.set_tile(Vector2i(18, 1), GameEnums.TileType.CROSSING)
	t.check(GroundTiles.source_for(map, Vector2i(18, 1), DAY) == GroundTiles.ROAD_MAIN,
			"the spine's crossing in the sidewalk rows before the tunnel is drawn as its road")
