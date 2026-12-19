extends RefCounted
## Two answers of `CityMap` about a tile, asked on a hand-drawn map: **which ground is a street**
## (`is_street()`: a sidewalk, a road or a crossing, and nothing else) and **which tiles are the
## home block** (`is_on_home_block()`: the block's whole lot, never only the notch the front door
## stands in). And how deep the border drawn outside the map is (`outside_depth()`).
##
## One tile is set to each kind in turn and one home block is recorded with its notch, so what is asked
## is the map's answer to the ground and the home it was handed, with no generator in the case.

const HOME_BLOCK := Vector2i(2, 1)

func run(t: TestRunner) -> void:
	_test_a_street_is_a_sidewalk_a_road_or_a_crossing(t)
	_test_the_home_block_is_its_whole_block_and_nothing_beside_it(t)
	_test_the_border_is_a_block_deep(t)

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
	t.check(CityMap.new(Lattices.game()).outside_depth() == 8, "the border outside the game's map is eight tiles deep")
	for block: int in [8, 12]:
		t.check(CityMap.new(Lattices.seven_up_six_across(block, 2)).outside_depth() == block,
				"and a block deep on blocks of %d tiles, whatever the streets' widths" % block)
