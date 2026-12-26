extends RefCounted
## Two answers of `CityMap` about a tile, asked on a hand-drawn map: **which ground is a street**
## (`is_street()`: a sidewalk, a road or a crossing, and nothing else) and **which tiles are the
## home block** (`is_on_home_block()`: the block's whole lot, never only the notch the front door
## stands in). And how deep the border drawn outside the map is (`outside_depth()`).
##
## One tile is set to each kind in turn and one home block is recorded with its notch, so what is asked
## is the map's answer to the ground and the home it was handed, with no generator in the case.
##
## And the three answers that are made of the street's own width, each asked on a map whose streets run up the
## screen seven tiles wide and across it six (`Lattices.seven_up_six_across()`), where a pick of the other
## direction's street is a wrong answer: whether a disc of ground covers the main road's carriageway
## (`main_road_has_any_of()`), where a precinct begins and ends along its street (`street_kind()`) and where its
## posts stand (`post_positions()`). The expected tiles are counted out by hand from the lattice drawn in
## `_odd_map()`.

const HOME_BLOCK := Vector2i(2, 1)

func run(t: TestRunner) -> void:
	_test_a_street_is_a_sidewalk_a_road_or_a_crossing(t)
	_test_the_home_block_is_its_whole_block_and_nothing_beside_it(t)
	_test_the_border_is_a_block_deep(t)
	_test_the_main_road_is_covered_by_a_disc_in_the_streets_own_columns(t)
	_test_a_precinct_runs_from_the_road_edge_of_its_first_crossroads_to_that_of_its_last(t)
	_test_a_precincts_posts_stand_across_its_own_road_at_each_end(t)

func _test_a_street_is_a_sidewalk_a_road_or_a_crossing(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	var at := Vector2i(5, 5)
	var streets: Array[GameEnums.TileType] = [GameEnums.TileType.SIDEWALK,
			GameEnums.TileType.ROAD, GameEnums.TileType.CROSSING]
	var not_streets: Array[GameEnums.TileType] = [GameEnums.TileType.BUILDING,
			GameEnums.TileType.PARK, GameEnums.TileType.ALLEY, GameEnums.TileType.HOME]
	for type in streets:
		map.set_tile(at, type)
		t.check(map.is_street(at), "%s is a street tile" % GameEnums.TileType.keys()[type])
	for type in not_streets:
		map.set_tile(at, type)
		t.check(not map.is_street(at), "%s is not a street tile" % GameEnums.TileType.keys()[type])

func _test_the_home_block_is_its_whole_block_and_nothing_beside_it(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	var block := Lattices.game().block_rect(HOME_BLOCK)
	map.record_home_block(HOME_BLOCK)
	map.lay_home(Rect2i(block.position + Vector2i(3, 0), Vector2i(2, 2)))
	t.check(map.is_on_home_block(block.position + Vector2i(3, 0)),
			"the notch the front door stands in is on the home block")
	t.check(map.is_on_home_block(block.end - Vector2i.ONE),
			"the far corner of the block, outside the notch, is on the home block")
	t.check(not map.is_on_home_block(block.position - Vector2i(1, 0)),
			"the street beside the block is not")
	t.check(not map.is_on_home_block(Lattices.game().block_rect(HOME_BLOCK + Vector2i.RIGHT).position),
			"the next block is not")

func _test_the_border_is_a_block_deep(t: TestRunner) -> void:
	t.check(CityMap.new(Lattices.game()).outside_depth() == Lattices.across().block(),
			"the border outside the game's map is a block deep (%d tiles)" % CityMap.new(Lattices.game()).outside_depth())
	for block: int in [8, 12]:
		t.check(CityMap.new(Lattices.seven_up_six_across(block, 2)).outside_depth() == block,
				"and a block deep on blocks of %d tiles, whatever the streets' widths" % block)

## The map of streets seven tiles wide up the screen and six across it, on blocks of eight with sidewalks of two:
## the streets running up start at x = 0, 15, 30 (sidewalk, three road tiles, sidewalk), the ones running across
## at y = 0, 14, 28 (sidewalk, two road tiles, sidewalk). Street 1 each way is laid from its first block's edge: the
## column of x = 15 to 21 for the rows 0 to 11 and the row of y = 14 to 19 for the columns 0 to 39.
func _odd_map() -> CityMap:
	var map := CityMap.new(Lattices.seven_up_six_across(8, 2))
	Lattices.lay_a_street(map, Vector2i(15, 0), 12, true)
	Lattices.lay_a_street(map, Vector2i(0, 14), 40, false)
	return map

## The main road is the street running up the screen at corridor 1, its columns x = 15 to 21. A disc that
## covers only the road tile (21, 16), the last column of the spine over the street across it, is the main road's;
## one that covers only (14, 16) and (22, 16), the road tiles of that street beside the spine's columns, is not.
func _test_the_main_road_is_covered_by_a_disc_in_the_streets_own_columns(t: TestRunner) -> void:
	var map := _odd_map()
	map.lay_main_road(1)
	var radius := 20.0
	t.check(map.main_road_has_any_of(ShutGround.disc(map.tile_to_world(Vector2i(21, 16)), radius).tiles_within(map.grid())),
			"a disc over the spine's last column (x = 21) covers its carriageway")
	t.check(not map.main_road_has_any_of(ShutGround.disc(map.tile_to_world(Vector2i(14, 16)), radius).tiles_within(map.grid())),
			"a disc over the road just west of the spine (x = 14) is not the main road's")
	t.check(not map.main_road_has_any_of(ShutGround.disc(map.tile_to_world(Vector2i(22, 16)), radius).tiles_within(map.grid())),
			"a disc over the road just east of the spine (x = 22) is not the main road's")

## A precinct is paved from the road's edge of the crossroads before its first block to that of the crossroads past
## its last. The span `(axis, corridor, first block, last block)` of blocks 1 and 2 of street 1: along a street
## running up the screen it is the rows 18 to 43 (the streets across it are at y = 14 and 42, road edges
## at 14 + 4 and 42 + 2), along one running across it the columns 20 to 46 (the streets up it are at x = 15 and
## 45, road edges at 15 + 5 and 45 + 2).
func _test_a_precinct_runs_from_the_road_edge_of_its_first_crossroads_to_that_of_its_last(t: TestRunner) -> void:
	var map := _odd_map()
	map.add_precinct(Vector4i(1, 1, 1, 2))
	map.add_precinct(Vector4i(0, 1, 1, 2))
	var pedestrian := GameEnums.StreetKind.PEDESTRIAN
	var ordinary := GameEnums.StreetKind.ORDINARY
	for along: int in [17, 44, 100]:
		t.check(map.street_kind(true, 1, along) == ordinary, "row %d is not paved on the street running up" % along)
	for along: int in [18, 30, 43]:
		t.check(map.street_kind(true, 1, along) == pedestrian, "row %d is paved on the street running up" % along)
	for along: int in [19, 47, 100]:
		t.check(map.street_kind(false, 1, along) == ordinary, "column %d is not paved on the street across" % along)
	for along: int in [20, 30, 46]:
		t.check(map.street_kind(false, 1, along) == pedestrian, "column %d is paved on the street across" % along)

## A row of posts stands across the carriageway band at each end of a precinct, 14 px apart and centred in the
## band. On the street running up (a road of 96 px, the band x = 544 to 640) that is seven posts at x = 550, 564 ...
## 634 on the rows 18 and 43; on the one running across (a road of 64 px, the band y = 512 to 576) it is five
## posts at y = 516, 530 ... 572 on the columns 20 and 46, all at the middle of their tile.
func _test_a_precincts_posts_stand_across_its_own_road_at_each_end(t: TestRunner) -> void:
	var map := _odd_map()
	map.add_precinct(Vector4i(1, 1, 1, 2))
	var expected: Array[Vector2] = []
	for y: float in [18.5 * 32.0, 43.5 * 32.0]:
		for i in 7:
			expected.append(Vector2(550.0 + 14.0 * i, y))
	t.check(map.post_positions() == expected, "the posts of a street running up: %s" % [map.post_positions()])
	var across := _odd_map()
	across.add_precinct(Vector4i(0, 1, 1, 2))
	var expected_across: Array[Vector2] = []
	for x: float in [20.5 * 32.0, 46.5 * 32.0]:
		for i in 5:
			expected_across.append(Vector2(x, 516.0 + 14.0 * i))
	t.check(across.post_positions() == expected_across, "the posts of a street across: %s" % [across.post_positions()])
