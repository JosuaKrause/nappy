extends RefCounted
## **Every reader of a building's front asks its `FrontGrid`**, shown on a grid of a bay and a floor
## of two tiles each: what a window's place, a shop's width, a door, a poster's place, a fire
## escape's balcony and the neighbor's boarded window are on a front whose bay is 64 px and whose
## floor is 64 px, so that a later pull request that makes them two tiles changes only the grid's
## numbers.
##
## **One suite across the readers, for one reason**: the guarantee is that no reader takes a tile for a
## bay or a floor, which spans `Building` (its drawing and what it answers: `facade()`,
## `blank_ground_floor_cells()`, the way in) and `CityFronts` (the neighbor's window), and no one
## reader's own suite can say it of the others. The grid is a value, so it is built as it is; the fronts are real
## `Building`s stood by hand as `tests/test_ground_floor.gd` stands them, and the fronts of the city
## are a hand-made `CityFronts` over one of them. What `BuildingFire` and the crane do on a grid of
## two are `tests/test_building_fire.gd`'s and `tests/test_road_closure_crane.gd`'s.

const UI := preload("res://tests/ui_screens.gd")
const FrontReads := preload("res://tests/front_reads.gd")

## The grid every case stands on: a bay and a floor of two tiles.
const BAY := 2
const FLOOR := 2

func run(t: TestRunner) -> void:
	await _test_a_front_lays_its_windows_and_door_out_on_bays_and_floors(t)
	await _test_a_shop_is_as_wide_as_the_grid_says(t)
	await _test_a_poster_hangs_in_a_blank_bay(t)
	await _test_a_fire_escape_stands_in_a_bay_on_the_floor_lines(t)
	await _test_the_neighbors_window_is_boarded_in_a_bay_on_a_floor(t)

## A building of `footprint` px with `height` px of wall, standing at `position`, divided by `grid`
## before it is in the tree, as `City` divides each as it stands it.
static func _stand(t: TestRunner, grid: FrontGrid, district: int, footprint: Vector2, height: float,
		position := Vector2(500.0, 700.0)) -> Building:
	var building := FrontReads.new_building()
	building.stand_on(Rect2i(), footprint, 0, district as GameEnums.BlockPurpose, height)
	building.use_front_grid(grid)
	building.position = position
	t.add_child(building)
	return building

## How many floors the building's front has, by how high its wall's head stands.
static func _floors_of(building: Building) -> int:
	return roundi(-building.facade().head() / building.facade().grid().floor_height())

static func _look(t: TestRunner, building: Building) -> FrontReads:
	await UI.frames(t, 2)
	return FrontReads.look(building)

## A residential front eight tiles wide and four rows of wall high is four bays and two floors:
## the ground floor has no windows, the upper floor one in every bay, each at its bay's cell, and the
## wall's head is two floors up.
func _test_a_front_lays_its_windows_and_door_out_on_bays_and_floors(t: TestRunner) -> void:
	var grid := FrontGrid.new(BAY, FLOOR)
	var building := _stand(t, grid, GameEnums.BlockPurpose.RESIDENTIAL, Vector2(256.0, 192.0), 128.0)
	var front := await _look(t, building)
	t.check(building.bays() == 4 and _floors_of(building) == 2,
			"eight tiles of lot and four rows of wall are four bays and two floors (%d, %d)"
			% [building.bays(), _floors_of(building)])
	var facade := building.facade()
	t.check(facade.grid() == grid, "the facade is divided by the building's grid")
	t.check(is_equal_approx(facade.head(), -grid.height_of(2)), "the wall's head is two floors up")
	t.check(facade.open_runs() == ([Vector2i(0, 4)] as Array[Vector2i]),
			"the open front is its four bays (%s)" % [facade.open_runs()])
	var windows := facade.windows()
	t.check(windows.size() == 4, "a window in each bay of the one upper floor (%d)" % windows.size())
	for cell: Vector2i in windows:
		var corner: Vector2 = windows[cell]
		var cell_rect := grid.window_rect(cell.x, cell.y)
		t.check(cell.y == 1 and is_equal_approx(corner.x, cell_rect.position.x)
				and absf(corner.y - cell_rect.position.y) <= 2.0,
				"the window of bay %d on floor %d is in its bay's cell (%s, cell %s)"
				% [cell.x, cell.y, corner, cell_rect])
	var drawn := front.window_cells()
	drawn.sort()
	t.check(drawn == ([Vector2i(0, 3), Vector2i(2, 3), Vector2i(4, 3), Vector2i(6, 3)] as Array[Vector2i]),
			"the windows are drawn one to a bay, at the top row of the floor's two (%s)" % [drawn])
	var door := front.door_col()
	t.check(is_finite(facade.entrance()) and door >= 0
			and is_equal_approx(facade.entrance(), grid.window_rect(door / BAY, 0).position.x),
			"the entrance door stands in its bay, whose tile columns hold the door's middle: column %d, at %s" % [door, facade.entrance()])
	var way_in := building.way_in_local_point(0.0)
	t.check(is_equal_approx(way_in.y, -grid.floor_height() * 0.5),
			"the way in is half a floor up the door (%s)" % [way_in])
	building.free()

## A commercial front's shops are `FrontGrid.shop_bays()` bays wide: four bays hold two, one at each
## end of the front, and the way in leads to the nearer one's middle.
func _test_a_shop_is_as_wide_as_the_grid_says(t: TestRunner) -> void:
	var grid := FrontGrid.new(BAY, FLOOR)
	var building := _stand(t, grid, GameEnums.BlockPurpose.COMMERCIAL, Vector2(256.0, 192.0), 128.0)
	var front := await _look(t, building)
	var facade := building.facade()
	var shop := grid.width_of(grid.shop_bays())
	t.check(facade.shops().size() == 2 and is_equal_approx(facade.shops()[0], 0.0)
			and is_equal_approx(facade.shops()[1], shop),
			"two shops, each %d px wide (%s)" % [shop, facade.shops()])
	var shops_drawn: Array[int] = []
	for col in building.columns():
		if front.ground_floor_at(col) != &"" and front.ground_floor_at(col) != Building.WALL_BASE:
			shops_drawn.append(col)
	t.check(shops_drawn == ([0, 4] as Array[int]),
			"a shop is drawn from the first tile of its first bay (%s)" % [shops_drawn])
	var west := -building.columns() * Building.TILE * 0.5
	t.check(is_equal_approx(building.way_in_local_point(west + 10.0).x, west + shop * 0.5)
			and is_equal_approx(building.way_in_local_point(west + 250.0).x, west + shop * 1.5),
			"the way in is the middle of the nearer shop")
	building.free()

## The poster's place is one method, `blank_ground_floor_cells()`: a ground-floor cell a bay wide and a
## floor high for each bay with nothing on it, which `bay_of_cell()` names by its bay.
func _test_a_poster_hangs_in_a_blank_bay(t: TestRunner) -> void:
	var grid := FrontGrid.new(BAY, FLOOR)
	var building := _stand(t, grid, GameEnums.BlockPurpose.RESIDENTIAL, Vector2(256.0, 192.0), 128.0)
	await _look(t, building)
	var west := -building.columns() * Building.TILE * 0.5
	var door_bay := roundi(building.facade().entrance() / grid.bay_width())
	var cells := building.blank_ground_floor_cells()
	t.check(not cells.is_empty(), "the fixture has blank ground floor")
	var blank: Array[int] = []
	for cell in cells:
		var bay := building.bay_of_cell(cell)
		blank.append(bay)
		var made := grid.window_rect(bay, 0)
		t.check(cell == Rect2(made.position + Vector2(west, 0.0), made.size),
				"the cell of bay %d is a bay wide and a floor high (%s)" % [bay, cell])
	for bay in building.bays():
		var holds_something := bay == door_bay or building.facade().standing_out().size() > 0
		t.check(blank.has(bay) or holds_something, "bay %d has nothing on it and is blank (%s)" % [bay, blank])
	t.check(not blank.has(door_bay), "the door's bay is not blank")
	building.free()

## A fire escape stands in the middle of a bay with a balcony on each floor line above the ground
## floor's: on a front three floors high, two balconies to an escape, each on its floor's line. Which
## fronts roll an escape is the building's own roll, so the fronts of a row are tried until some do.
func _test_a_fire_escape_stands_in_a_bay_on_the_floor_lines(t: TestRunner) -> void:
	var grid := FrontGrid.new(BAY, FLOOR)
	var carrying := 0
	for i in 24:
		var building := _stand(t, grid, GameEnums.BlockPurpose.RESIDENTIAL, Vector2(448.0, 256.0), 192.0,
				Vector2(500.0 + 137.0 * i, 700.0))
		await _look(t, building)
		var overlays := building.facade().standing_out()
		if overlays.is_empty():
			building.free()
			continue
		carrying += 1
		var floors := _floors_of(building)
		t.check(floors == 3 and overlays.size() % (floors - 1) == 0,
				"a front of %d floors carries %d balconies to an escape (%d)" % [floors, floors - 1, overlays.size()])
		for overlay in overlays:
			var along := overlay.foot().x
			var up := overlay.foot().y
			t.check(is_equal_approx(fposmod(along, grid.bay_width()), grid.bay_width() * 0.5),
					"a balcony stands in the middle of a bay (%s)" % [overlay.foot()])
			t.check(is_equal_approx(fposmod(up, grid.floor_height()), 0.0) and up <= 0.0
					and up >= -grid.height_of(floors - 2),
					"a balcony's foot is on a floor line (%s)" % [overlay.foot()])
		building.free()
	t.check(carrying > 0, "some of the fronts carry an escape (%d of 24)" % carrying)

## The neighbor's window is boarded on the third floor in the bay whose middle is nearest her door, and
## drawn so: on a front four floors high, the window is at floor 3 and the bay's own cell.
func _test_the_neighbors_window_is_boarded_in_a_bay_on_a_floor(t: TestRunner) -> void:
	var grid := FrontGrid.new(BAY, FLOOR)
	var position := Vector2(500.0, 700.0)
	var building := _stand(t, grid, GameEnums.BlockPurpose.RESIDENTIAL, Vector2(256.0, 320.0), 256.0, position)
	# Her door, 26px wide, a few pixels east of the middle of the front: bay 2's middle is nearest.
	var door := Vector2(position.x + 7.0, position.x + 33.0)
	building.mark_as_her_building(true, door)
	await _look(t, building)
	var buildings: Array[Building] = [building]
	var fronts := CityFronts.over(buildings, null, door, null, null, RunTrace.new())
	fronts.board_neighbor_window()
	var front := await _look(t, building)
	t.check(_floors_of(building) == 4 and building.neighbor_window_floor() == 3,
			"the window is on the third floor of four (%d)" % building.neighbor_window_floor())
	t.check(building.neighbor_window_bay() == 2 and building.has_window_at(3, 2),
			"the window is in the bay nearest her door (%d)" % building.neighbor_window_bay())
	var boarded: Array[Vector2] = []
	for entry in front.painted():
		if entry.picture == Building.NEIGHBOR_WINDOW_SEALED:
			boarded.append(entry.at)
	var west := -building.columns() * Building.TILE * 0.5
	t.check(boarded.size() == 1 and boarded[0] == grid.window_rect(2, 3).position + Vector2(west, 0.0),
			"one boarded window is drawn, in the cell of bay 2 on floor 3 (%s)" % [boarded])
	building.free()
