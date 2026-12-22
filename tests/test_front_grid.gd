extends RefCounted
## `FrontGrid`, how a front is divided into bays and floors: the sizes, the counts and the places it
## answers, on a grid of a bay and a floor of two tiles each and on others that are not square, so
## that no answer holds only because a bay and a floor are the same size. What reads a front through
## it is `tests/test_front_grid_readers.gd`'s.

func run(t: TestRunner) -> void:
	_test_a_bay_and_a_floor_are_as_many_tiles_as_the_grid_says(t)
	_test_a_front_has_the_whole_bays_and_floors_its_tiles_make(t)
	_test_the_bays_that_cover_a_distance(t)
	_test_a_tile_is_in_the_bay_and_floor_that_hold_it(t)
	_test_a_window_stands_in_the_cell_of_its_bay(t)

func _test_a_bay_and_a_floor_are_as_many_tiles_as_the_grid_says(t: TestRunner) -> void:
	var grid := FrontGrid.new(2, 2)
	var tile := float(Tuning.TILE_SIZE)
	t.check(grid.bay_width() == 2.0 * tile and grid.floor_height() == 2.0 * tile,
			"a bay and a floor of two tiles are two tiles wide and high")
	t.check(grid.width_of(3) == 6.0 * tile and grid.tiles_of_bays(3) == 6,
			"three bays are six tiles wide")
	t.check(FrontGrid.new(1, 2).tiles_of_floors(3) == 6 and FrontGrid.new(2, 1).tiles_of_floors(3) == 3,
			"three floors are six tiles high at two tiles a floor, whatever a bay is")
	var lanky := FrontGrid.new(3, 2)
	t.check(lanky.bay_width() == 3.0 * tile and lanky.floor_height() == 2.0 * tile,
			"a bay's width and a floor's height are each its own")

func _test_a_front_has_the_whole_bays_and_floors_its_tiles_make(t: TestRunner) -> void:
	var grid := FrontGrid.new(2, 2)
	t.check(grid.bays_in(8) == 4 and grid.floors_in(6) == 3,
			"eight tiles are four bays, six rows three floors")
	t.check(grid.bays_in(7) == 3 and grid.floors_in(5) == 2,
			"what is left over is no bay and no floor")
	t.check(grid.bays_in(1) == 0 and grid.floors_in(1) == 0,
			"a front narrower than a bay has none, a wall lower than a floor none")
	var wide := FrontGrid.new(3, 1)
	t.check(wide.bays_in(10) == 3 and wide.floors_in(5) == 5,
			"bays and floors are counted each on its own number")

func _test_the_bays_that_cover_a_distance(t: TestRunner) -> void:
	var grid := FrontGrid.new(2, 2)
	t.check(FrontGrid.new(1, 1).bays_covering(120.0) == 4 and grid.bays_covering(120.0) == 2
			and FrontGrid.new(4, 1).bays_covering(120.0) == 1,
			"the fewest bays that are 120 px or more are four of 32 px, two of 64 and one of 128")
	t.check(grid.bays_covering(128.0) == 2, "a distance of exactly two bays is those two")

func _test_a_tile_is_in_the_bay_and_floor_that_hold_it(t: TestRunner) -> void:
	var grid := FrontGrid.new(2, 3)
	t.check(grid.bay_of_tile(0) == 0 and grid.bay_of_tile(1) == 0 and grid.bay_of_tile(2) == 1
			and grid.bay_of_tile(7) == 3, "a bay holds two columns")
	t.check(grid.floor_of_tile(0) == 0 and grid.floor_of_tile(2) == 0 and grid.floor_of_tile(3) == 1,
			"a floor holds three rows")
	t.check(grid.ends_a_floor(2) and grid.ends_a_floor(5) and not grid.ends_a_floor(3)
			and not grid.ends_a_floor(0), "every third row ends a floor")

func _test_a_window_stands_in_the_cell_of_its_bay(t: TestRunner) -> void:
	var grid := FrontGrid.new(2, 3)
	var window := grid.window_rect(1, 2)
	t.check(window == Rect2(Vector2(64.0, -288.0), Vector2(64.0, 96.0)),
			"the window of bay 1 on floor 2 is a bay wide and a floor high, from the foot up: %s" % window)
