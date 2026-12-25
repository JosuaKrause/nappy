extends RefCounted
## `FrontGrid`, how a front is divided into bays and floors: the sizes and the counts it
## answers, on a grid of a bay and a floor of two tiles each and on others that are not square, so
## that no answer holds only because a bay and a floor are the same size. What reads a front through
## it is `tests/test_front_grid_readers.gd`'s.

func run(t: TestRunner) -> void:
	_test_a_bay_and_a_floor_are_as_many_tiles_as_the_grid_says(t)
	_test_a_front_has_the_whole_bays_and_floors_its_tiles_make(t)
	_test_a_row_is_in_the_floor_that_holds_it(t)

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

func _test_a_row_is_in_the_floor_that_holds_it(t: TestRunner) -> void:
	var grid := FrontGrid.new(2, 3)
	t.check(grid.floor_of_tile(0) == 0 and grid.floor_of_tile(2) == 0 and grid.floor_of_tile(3) == 1,
			"a floor holds three rows")
