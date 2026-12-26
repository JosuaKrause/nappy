extends RefCounted
## `GroundTiles`, which source a tile of the city has, on streets that are not alike: a sidewalk's curb is
## chosen by the street the tile is in, so on a lattice whose streets are seven tiles wide up the screen
## and six across it a reader that asks the other direction's lanes picks the wrong tile; and a crack
## keeps off a road's line, the main road and a crossing. Bare maps with a street laid along each
## direction are all it needs.

const DAY := 1

func run(t: TestRunner) -> void:
	_test_the_curbs_are_those_of_the_street_the_tile_is_in(t)
	_test_a_crack_keeps_off_what_is_painted_on_the_road(t)

func _test_the_curbs_are_those_of_the_street_the_tile_is_in(t: TestRunner) -> void:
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

## On the last day, on three lattices (the game's, the one of the widths the player chose, and one whose roads are four and
## five tiles), the tiles of a road that lie at its middle, where its line is, are whole, and so is all of the main road and
## every crossing, while tiles of the same road's lanes away from the middle crack where the road has any.
func _test_a_crack_keeps_off_what_is_painted_on_the_road(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.the_players_streets(), Lattices.nine_up_eight_across(8, 2)]:
		var map := CityMap.new(lattice)
		map.lay_main_road(2)
		StreetLayout.lay(map)
		var beside := 0
		var painted := 0
		var cracked := 0
		for tile in map.rect_tiles(Rect2i(Vector2i.ZERO, map.size_in_tiles())):
			var crossing := map.tile_at(tile) == GameEnums.TileType.CROSSING
			if not crossing and map.tile_at(tile) != GameEnums.TileType.ROAD:
				continue
			var whole := GroundTiles.source_for(map, tile, Tuning.RUN_LENGTH_DAYS) == GroundTiles.ROAD
			var on_main := lattice.up().index_at(tile.x) == 2 and lattice.up().offset_at(tile.x) >= 0
			if crossing or on_main or _is_on_a_line(lattice, tile):
				painted += int(not whole)
			else:
				beside += 1
				cracked += int(not whole)
		t.check(painted == 0, "no crack lies on a line, a crossing or the main road (%d)" % painted)
		t.check(cracked > 0, "and the rest of the road does crack (%d of %d)" % [cracked, beside])

## Whether the middle of the street `tile` is beside a block in lies on it or on its edge.
func _is_on_a_line(lattice: StreetLattice, tile: Vector2i) -> bool:
	var x := lattice.up().offset_at(tile.x)
	var y := lattice.across().offset_at(tile.y)
	if (x >= 0) == (y >= 0):
		return false
	var street := lattice.up() if x >= 0 else lattice.across()
	var offset := maxi(x, y)
	return absf((street.px_of(offset) + street.px_of(offset + 1)) - street.width_px()) \
			<= street.px_of(offset + 1) - street.px_of(offset)
