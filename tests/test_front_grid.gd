extends RefCounted
## `FrontGrid`, how a front is divided into bays and floors: the sizes, the counts and the places it
## answers, on a grid of a bay and a floor of two tiles each and on others that are not square, so
## that no answer holds only because a bay and a floor are the same size. The readers of a front
## (`Building`, `BuildingFire`, the road closures' crane) are held to asking it by their own suites,
## which hand them a grid of two.

func run(t: TestRunner) -> void:
	_test_a_bay_and_a_floor_are_as_many_tiles_as_the_grid_says(t)
	_test_a_front_has_the_bays_and_floors_its_tiles_make(t)
	_test_a_tile_is_in_the_bay_and_floor_that_hold_it(t)
	_test_a_window_and_a_door_stand_in_the_cell_of_their_bay(t)

func _test_a_bay_and_a_floor_are_as_many_tiles_as_the_grid_says(t: TestRunner) -> void:
	var grid := FrontGrid.new(2, 2)
	var tile := float(Tuning.TILE_SIZE)
	t.check(grid.bay_width() == 2.0 * tile and grid.floor_height() == 2.0 * tile,
			"a bay and a floor of two tiles are two tiles wide and high")
	t.check(grid.width_of(3) == 6.0 * tile and grid.height_of(4) == 8.0 * tile,
			"three bays are six tiles wide, four floors eight high")
	t.check(grid.tiles_of_bays(3) == 6 and grid.tiles_of_floors(4) == 8,
			"the same, counted in tiles")
	var lanky := FrontGrid.new(3, 2)
	t.check(lanky.bay_width() == 3.0 * tile and lanky.floor_height() == 2.0 * tile,
			"a bay's width and a floor's height are each its own")

func _test_a_front_has_the_bays_and_floors_its_tiles_make(t: TestRunner) -> void:
	var grid := FrontGrid.new(2, 2)
	t.check(grid.bays_in(8) == 4 and grid.floors_in(6) == 3, "eight tiles are four bays, six rows three floors")
	t.check(grid.bays_in(7) == 4 and grid.floors_in(5) == 3,
			"a part of a bay or a floor counts as one")
	t.check(grid.bays_in(0) == 1 and grid.floors_in(0) == 1, "a front has a bay and a floor at the least")
	var wide := FrontGrid.new(3, 1)
	t.check(wide.bays_in(9) == 3 and wide.floors_in(5) == 5,
			"bays and floors are counted each on its own number")
	t.check(grid.bays_covering(96.0) == 2 and FrontGrid.new(1, 1).bays_covering(96.0) == 3,
			"the bays that cover a width are as many as its pixels need")
	t.check(grid.bays_covering(128.0) == 2, "a width of exactly the bays is those bays, no more")

func _test_a_tile_is_in_the_bay_and_floor_that_hold_it(t: TestRunner) -> void:
	var grid := FrontGrid.new(2, 2)
	t.check(grid.bay_of_tile(0) == 0 and grid.bay_of_tile(1) == 0 and grid.bay_of_tile(2) == 1
			and grid.bay_of_tile(7) == 3, "a bay holds two columns")
	t.check(grid.floor_of_tile(0) == 0 and grid.floor_of_tile(3) == 1 and grid.floor_of_tile(4) == 2,
			"a floor holds two rows")
	t.check(grid.starts_a_bay(4) and not grid.starts_a_bay(5), "every second column starts a bay")
	t.check(grid.starts_a_floor(2) and not grid.starts_a_floor(3), "every second row starts a floor")
	t.check(grid.bay_at(0.0) == 0 and grid.bay_at(63.0) == 0 and grid.bay_at(64.0) == 1,
			"a pixel along the wall is in the bay it falls in")

func _test_a_window_and_a_door_stand_in_the_cell_of_their_bay(t: TestRunner) -> void:
	var grid := FrontGrid.new(2, 2)
	var window := grid.window_rect(1, 2)
	t.check(window == Rect2(Vector2(64.0, -192.0), Vector2(64.0, 64.0)),
			"the window of bay 1 on floor 2 is a bay wide and a floor high, from the foot up: %s" % window)
	var door := grid.door_rect(3)
	t.check(door == Rect2(Vector2(192.0, -64.0), Vector2(64.0, 64.0)),
			"the door of bay 3 stands in the ground floor's cell of that bay: %s" % door)
	t.check(grid.shop_bays() == 2 and grid.width_of(grid.shop_bays()) == 128.0,
			"a shop is two bays wide")
