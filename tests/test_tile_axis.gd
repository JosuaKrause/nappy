extends RefCounted
## **One axis of the tile grid** (`TileAxis`): where each column or row of tiles starts in px, and which one a
## place lies in, on a pattern of tile sizes that repeats along the whole axis, both ways past the map's edges.
## A tile of 32 px everywhere is today's city; the uneven patterns are what a street's tiles will be, and
## every answer is written out for them.
##
## The pattern 40, 40, 44, 40, 44, 40, 40, 32, 32 is nine tiles of 352 px: tile 2 starts at 80 and is 44 wide,
## tile 9 starts at 352 as tile 0 does at 0.

func run(t: TestRunner) -> void:
	_test_even_tiles_are_the_squares_of_a_plain_sum(t)
	_test_uneven_tiles_start_where_their_sizes_add_up(t)
	_test_a_place_is_in_the_tile_that_holds_it(t)
	_test_the_pattern_repeats_both_ways(t)
	_test_a_place_at_an_edge_is_in_a_tile(t)

static func _street() -> TileAxis:
	return TileAxis.new([40, 40, 44, 40, 44, 40, 40, 32, 32] as Array[int])

func _test_even_tiles_are_the_squares_of_a_plain_sum(t: TestRunner) -> void:
	var even := TileAxis.new([32] as Array[int])
	for place: float in [0.0, 0.5, 31.99, 32.0, 63.0, 1000.25, -0.01, -32.0, -33.0]:
		t.check(even.index_at(place) == floori(place / 32.0), "an even tile holds %s: %d" % [place, even.index_at(place)])
	for index: int in [-3, 0, 1, 7, 160]:
		t.check(even.start_of(index) == float(index * 32) and even.size_of(index) == 32.0,
				"even tile %d starts at %d and is 32 wide" % [index, index * 32])

func _test_uneven_tiles_start_where_their_sizes_add_up(t: TestRunner) -> void:
	var street := _street()
	var starts := [0.0, 40.0, 80.0, 124.0, 164.0, 208.0, 248.0, 288.0, 320.0, 352.0]
	for index in starts.size():
		t.check(street.start_of(index) == starts[index], "tile %d starts at %s: %s" % [index, starts[index], street.start_of(index)])
	t.check(street.size_of(2) == 44.0 and street.size_of(7) == 32.0, "tile 2 is 44 wide and tile 7 is 32")

func _test_a_place_is_in_the_tile_that_holds_it(t: TestRunner) -> void:
	var street := _street()
	for place: Array in [[0.0, 0], [39.99, 0], [40.0, 1], [79.0, 1], [80.0, 2], [123.9, 2], [124.0, 3], [287.9, 6],
			[288.0, 7], [319.9, 7], [320.0, 8], [351.9, 8]]:
		t.check(street.index_at(float(place[0])) == int(place[1]),
				"%s lies in tile %d: %d" % [place[0], place[1], street.index_at(float(place[0]))])

func _test_the_pattern_repeats_both_ways(t: TestRunner) -> void:
	var street := _street()
	for index in range(-20, 21):
		t.check(street.index_at(street.start_of(index)) == index and street.index_at(street.start_of(index + 1) - 0.01) == index,
				"tile %d holds its own first place and the place before the next" % index)
	t.check(street.start_of(9) == 352.0 and street.start_of(-1) == -32.0 and street.start_of(18) == 704.0,
			"the pattern's 352 px recur every nine tiles, back past the origin too")

func _test_a_place_at_an_edge_is_in_a_tile(t: TestRunner) -> void:
	var street := _street()
	var wide := TileAxis.new(([40, 40, 44, 40, 44, 40, 40] as Array[int]) + _thirty_twos(10))
	for pair: Array in [[street, 9], [wide, 17]]:
		var axis: TileAxis = pair[0]
		var tiles: int = pair[1]
		t.check(axis.index_at(-1.0e-15) == -1 and axis.index_at(-1.0e-14) == -1 and axis.index_at(-0.0001) == -1,
				"a place just below 0 is in the tile before the first, and the lookup stays inside the period")
		t.check(axis.index_at(0.0) == 0 and axis.index_at(axis.start_of(tiles) - 1.0e-9) == tiles - 1
				and axis.index_at(axis.start_of(tiles)) == tiles and axis.index_at(axis.start_of(tiles) + 1.0e-9) == tiles,
				"a place at the end of a period is in the first tile of the next, and just below it in the last")
		for index in range(-2, 2 * tiles + 2):
			var start := axis.start_of(index)
			t.check(axis.index_at(start) == index and axis.index_at(start - 1.0e-12) == index - 1
					and axis.index_at(start + 1.0e-9) == index,
					"tile %d holds its own start, and the place a hair before it is in the tile before" % index)

static func _thirty_twos(count: int) -> Array[int]:
	var sizes: Array[int] = []
	sizes.resize(count)
	sizes.fill(32)
	return sizes
