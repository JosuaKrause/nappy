extends RefCounted
## `RouteCells`: the bands of the streets' lattice, as the route search's cells. Arithmetic over a
## lattice, so every case asks it of lattices and builds no city. What is held is what the route
## search stands on: every tile in exactly one cell, no cell over the edge of a sidewalk, a road or a
## block, and a junction's box three cells by three.

func run(t: TestRunner) -> void:
	_test_a_streets_bands_are_its_cells(t)
	_test_a_block_is_cut_in_cells_of_two(t)
	for lattice: StreetLattice in [Lattices.game(), Lattices.seven_up_six_across(8, 2),
			Lattices.seven_up_six_across(10, 2), Lattices.seven_up_six_across(9, 1),
			Lattices.the_players_streets()]:
		_test_every_tile_is_in_the_one_cell_that_holds_it(t, lattice)
		_test_no_cell_straddles_two_kinds_of_ground(t, lattice)
		_test_a_junctions_box_is_three_cells_by_three(t, lattice)
	_test_a_tile_outside_the_map_has_a_cell(t)
	_test_the_middle_of_a_cell(t)

## The widths, in tiles, of `count` cells along the top of `cells`' map from its left edge, or down its
## left edge from the top where `down`.
func _widths(cells: RouteCells, count: int, down: bool) -> Array[int]:
	var found: Array[int] = []
	for index in count:
		var rect := cells.rect_of(Vector2i(0, index) if down else Vector2i(index, 0))
		found.append(rect.size.y if down else rect.size.x)
	return found

func _test_a_streets_bands_are_its_cells(t: TestRunner) -> void:
	var cells := RouteCells.new(Lattices.seven_up_six_across(8, 2))
	var across_seven := _widths(cells, 3, false)
	var across_six := _widths(cells, 3, true)
	t.check(across_seven == [2, 3, 2],
			"a street of seven is cells of two, three and two tiles (%s)" % [across_seven])
	t.check(across_six == [2, 2, 2], "a street of six is three cells of two (%s)" % [across_six])

func _test_a_block_is_cut_in_cells_of_two(t: TestRunner) -> void:
	var eight := _widths(RouteCells.new(Lattices.seven_up_six_across(8, 2)), 8, false)
	t.check(eight == [2, 3, 2, 2, 2, 2, 2, 2],
			"a block of eight is four cells of two, and the next street follows it (%s)" % [eight])
	var ten := _widths(RouteCells.new(Lattices.seven_up_six_across(10, 2)), 10, false)
	t.check(ten == [2, 3, 2, 2, 2, 2, 2, 2, 2, 3],
			"a block of ten is five cells of two, and the next street follows it (%s)" % [ten])

## Both ways round: the tiles of the map's cells are all its tiles, each once, and each names the cell
## that holds it.
func _test_every_tile_is_in_the_one_cell_that_holds_it(t: TestRunner, lattice: StreetLattice) -> void:
	var cells := RouteCells.new(lattice)
	var holders := {}
	var strays := 0
	for y in cells.count().y:
		for x in cells.count().x:
			var cell := Vector2i(x, y)
			var rect := cells.rect_of(cell)
			for ty in range(rect.position.y, rect.end.y):
				for tx in range(rect.position.x, rect.end.x):
					var tile := Vector2i(tx, ty)
					holders[tile] = int(holders.get(tile, 0)) + 1
					if cells.cell_of(tile) != cell or not Rect2i(Vector2i.ZERO, lattice.map_tiles()).has_point(tile):
						strays += 1
	t.check(strays == 0, "every tile of a cell is on the map and names that cell (%d do not)" % strays)
	var shared := 0
	for tile: Vector2i in holders:
		shared += 1 if int(holders[tile]) != 1 else 0
	t.check(holders.size() == lattice.map_tiles().x * lattice.map_tiles().y and shared == 0,
			"the cells are the whole map, each tile in one (%d tiles, %d in more)" % [holders.size(), shared])

## What a coordinate stands on along one axis: which street's sidewalk or road, or which block.
func _band_at(street: StreetSection, coordinate: int) -> String:
	var offset := street.offset_at(coordinate)
	if offset < 0:
		return "block"
	if street.is_road(offset):
		return "road"
	return "near sidewalk" if offset < street.road_start() else "far sidewalk"

func _test_no_cell_straddles_two_kinds_of_ground(t: TestRunner, lattice: StreetLattice) -> void:
	var cells := RouteCells.new(lattice)
	var straddling := 0
	for down: bool in [false, true]:
		var street := lattice.across() if down else lattice.up()
		for index in (cells.count().y if down else cells.count().x):
			var rect := cells.rect_of(Vector2i(0, index) if down else Vector2i(index, 0))
			var from := rect.position.y if down else rect.position.x
			var to := rect.end.y if down else rect.end.x
			for coordinate in range(from, to):
				if _band_at(street, coordinate) != _band_at(street, from) \
						or street.index_at(coordinate) != street.index_at(from):
					straddling += 1
	t.check(straddling == 0, "streets of %d and %d: no cell is over the edge of a band (%d tiles are)"
			% [lattice.up().width(), lattice.across().width(), straddling])

func _test_a_junctions_box_is_three_cells_by_three(t: TestRunner, lattice: StreetLattice) -> void:
	var cells := RouteCells.new(lattice)
	for junction: Vector2i in [Vector2i(0, 0), Vector2i(3, 2)]:
		var box := lattice.box_rect(junction)
		var first := cells.rect_of(cells.cell_of(box.position))
		var last := cells.rect_of(cells.cell_of(box.position) + Vector2i(2, 2))
		t.check(first.position == box.position and last.end == box.end,
				"the box %s is three cells each way: %s to %s" % [box, first, last])

func _test_a_tile_outside_the_map_has_a_cell(t: TestRunner) -> void:
	var cells := RouteCells.new(Lattices.seven_up_six_across(8, 2))
	t.check(cells.cell_of(Vector2i(-1, -1)) == Vector2i(-1, -1),
			"the tile before the map's corner is in the cell before the first")
	t.check(cells.rect_of(Vector2i(-1, -1)) == Rect2i(-2, -2, 2, 2),
			"which is the last of a block before it")
	t.check(cells.cell_of(Vector2i(-15, 0)) == Vector2i(-7, 0),
			"a whole period before the map is a whole period of cells before it")

func _test_the_middle_of_a_cell(t: TestRunner) -> void:
	var cells := RouteCells.new(Lattices.seven_up_six_across(8, 2))
	t.check(cells.middle_of(Vector2i(1, 0)).is_equal_approx(Vector2(3.5, 1.0) * Tuning.TILE_SIZE),
			"the middle of a road three tiles wide is the middle of its second tile (%s)"
			% cells.middle_of(Vector2i(1, 0)))
