extends RefCounted
## `GroundTiles`, which ground picture a tile of the city shows, on streets that are not alike: the
## picture at a sidewalk's curb and at the road's middle line is chosen by the street the tile is in,
## so on a lattice whose streets are seven tiles wide up the screen and six across it a reader that
## asks the other direction's lanes picks the wrong tile. A bare map with a street laid along each
## direction is all it needs.

const DAY := 1

func run(t: TestRunner) -> void:
	_test_the_curb_and_the_middle_lines_are_those_of_the_street_the_tile_is_in(t)
	_test_the_middle_line_is_one_line_in_the_middle_of_the_road(t)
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
	t.check(GroundTiles.source_for(map, Vector2i(left + up.road_start() + 1, beside.y), DAY) == GroundTiles.ROAD_MIDDLE_UP,
			"the middle line of a street running up, whose road is three tiles, lies on the middle one")
	t.check(GroundTiles.source_for(map, Vector2i(beside.x, top + across.road_start()), DAY) == GroundTiles.ROAD_LINE_S
			and GroundTiles.source_for(map, Vector2i(beside.x, top + across.road_start() + 1), DAY) == GroundTiles.ROAD_LINE_N,
			"and that of one running across, whose road is two, on the seam between them")

## **A road has one middle line and it runs down the road's middle, whatever its tiles.** Across every road of three
## lattices (the game's, whose roads are two tiles; the one of the widths the player chose, whose road running up is 44,
## 40 and 44 px; and one whose roads are four and five), on an ordinary street and on a main road: where each tile's
## picture puts its line, or its half of one, is the road's middle in px, the halves make up one whole line, and every
## other tile of the road is plain asphalt.
func _test_the_middle_line_is_one_line_in_the_middle_of_the_road(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.the_players_streets(), Lattices.nine_up_eight_across(8, 2)]:
		for main_road: bool in [false, true]:
			_check_the_line_of(t, lattice, true, main_road)
		_check_the_line_of(t, lattice, false, false)

func _check_the_line_of(t: TestRunner, lattice: StreetLattice, runs_up: bool, main_road: bool) -> void:
	var map := CityMap.new(lattice)
	if main_road:
		map.lay_main_road(1)
	var street := lattice.streets(runs_up)
	var beside := lattice.block_rect(Vector2i.ONE).get_center()
	var plain := GroundTiles.ROAD_MAIN if main_road else GroundTiles.ROAD
	# Which side of its tile each half of a line lies on, as a share of the tile from its low edge.
	var halves := {GroundTiles.ROAD_LINE_E: 1.0, GroundTiles.ROAD_LINE_W: 0.0, GroundTiles.ROAD_LINE_S: 1.0,
			GroundTiles.ROAD_LINE_N: 0.0, GroundTiles.ROAD_MAIN_LINE_E: 1.0, GroundTiles.ROAD_MAIN_LINE_W: 0.0}
	var whole: Array[int] = [GroundTiles.ROAD_MAIN_MIDDLE_UP if main_road else GroundTiles.ROAD_MIDDLE_UP
			if runs_up else GroundTiles.ROAD_MIDDLE_ACROSS]
	var lines: Array[float] = []
	var carried := 0.0
	var others_plain := true
	for offset in range(street.road_start(), street.road_end()):
		var coordinate := street.start_of(1) + offset
		var tile := Vector2i(coordinate, beside.y) if runs_up else Vector2i(beside.x, coordinate)
		map.set_tile(tile, GameEnums.TileType.ROAD)
		# Day 0 cracks nothing, so a plain tile is the plain source.
		var source := GroundTiles.source_for(map, tile, 0)
		var low := street.px_of(offset)
		var wide := street.px_of(offset + 1) - low
		if halves.has(source):
			var side: float = halves[source]
			lines.append(low + wide * side)
			carried += 0.5
		elif source in whole:
			lines.append(low + wide * 0.5)
			carried += 1.0
		else:
			others_plain = others_plain and source == plain
	var named := "a road running %s of %d tiles%s" % ["up" if runs_up else "across", street.road(), ", the main one" if main_road else ""]
	t.check(carried == 1.0, "%s has one middle line (%.1f)" % [named, carried])
	t.check(lines.all(func(line: float) -> bool: return line == street.width_px() * 0.5),
			"and it runs at the road's middle, %.0f px from the street's edge (%s)" % [street.width_px() * 0.5, lines])
	t.check(others_plain, "and the road's other tiles are plain")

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
