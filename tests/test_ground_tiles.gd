extends RefCounted
## `GroundTiles`, which ground picture a tile of the city shows, on streets that are not alike: the
## picture at a sidewalk's curb and at the road's middle lines is chosen by the street the tile is in,
## so on a lattice whose streets are seven tiles wide up the screen and six across it a reader that
## asks the other direction's lanes picks the wrong tile. A bare map with a street laid along each
## direction is all it needs.

const DAY := 1

func run(t: TestRunner) -> void:
	_test_the_curb_and_the_middle_lines_are_those_of_the_street_the_tile_is_in(t)

func _test_the_curb_and_the_middle_lines_are_those_of_the_street_the_tile_is_in(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var map := CityMap.new(lattice)
	# A street running up the screen is the first one along x and a street running across it the first
	# one along y; the block between them is left bare, so a tile on only one street has no junction.
	var up := lattice.up()
	var across := lattice.across()
	var far := 10
	for offset in up.width():
		map.set_tile(Vector2i(offset, far), GameEnums.TileType.ROAD if up.is_road(offset)
				else GameEnums.TileType.SIDEWALK)
	for offset in across.width():
		map.set_tile(Vector2i(far, offset), GameEnums.TileType.ROAD if across.is_road(offset)
				else GameEnums.TileType.SIDEWALK)
	var curbs_up := up.curb_lanes()
	var curbs_across := across.curb_lanes()
	t.check(GroundTiles.source_for(map, Vector2i(curbs_up[0], far), DAY) == GroundTiles.SIDEWALK_KERB_E
			and GroundTiles.source_for(map, Vector2i(curbs_up[1], far), DAY) == GroundTiles.SIDEWALK_KERB_W,
			"a street running up has its curbs at offsets %s and the pictures face the road" % [curbs_up])
	t.check(GroundTiles.source_for(map, Vector2i(far, curbs_across[0]), DAY) == GroundTiles.SIDEWALK_KERB_S
			and GroundTiles.source_for(map, Vector2i(far, curbs_across[1]), DAY) == GroundTiles.SIDEWALK_KERB_N,
			"and one running across has its own, at offsets %s" % [curbs_across])
	var lanes_up := up.road_lanes()
	var lanes_across := across.road_lanes()
	t.check(GroundTiles.source_for(map, Vector2i(lanes_up[0], far), DAY) == GroundTiles.ROAD_LINE_E
			and GroundTiles.source_for(map, Vector2i(lanes_up[1], far), DAY) == GroundTiles.ROAD_LINE_W,
			"the middle line of a street running up lies on its own two road lanes %s" % [lanes_up])
	t.check(GroundTiles.source_for(map, Vector2i(far, lanes_across[0]), DAY) == GroundTiles.ROAD_LINE_S
			and GroundTiles.source_for(map, Vector2i(far, lanes_across[1]), DAY) == GroundTiles.ROAD_LINE_N,
			"and that of one running across on its own %s" % [lanes_across])
