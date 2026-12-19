extends RefCounted
## **The tile grid** (`TileGrid`): the px of every column and row of tiles, and the tile at a place, a tile's start,
## size and middle and the ground a rect of tiles covers. The two axes are real `TileAxis` values, plain
## numbers built as they are. Asked of the even grid of 32 px, which is today's city, and of a grid whose
## columns are 40, 40, 44, 40, 44, 40, 40 and 32 wide and whose rows are 36, 36, 48, 48, 36, 36 and 32 high
## in repeating periods of eight and seven tiles, where a tile is neither square nor like its neighbor.

func run(t: TestRunner) -> void:
	_test_the_even_grid_is_a_plain_multiple_of_its_side(t)
	_test_a_tile_is_where_its_column_and_row_put_it(t)
	_test_a_place_is_in_the_tile_whose_ground_holds_it(t)
	_test_a_rect_of_tiles_covers_the_ground_of_its_tiles(t)
	_test_each_axis_is_asked_by_its_direction(t)

static func _uneven() -> TileGrid:
	return TileGrid.new(TileAxis.new([40, 40, 44, 40, 44, 40, 40, 32] as Array[int]),
			TileAxis.new([36, 36, 48, 48, 36, 36, 32] as Array[int]))

func _test_the_even_grid_is_a_plain_multiple_of_its_side(t: TestRunner) -> void:
	var even := TileGrid.new(TileAxis.new([32] as Array[int]), TileAxis.new([32] as Array[int]))
	for tile: Vector2i in [Vector2i.ZERO, Vector2i(3, 5), Vector2i(159, 159), Vector2i(-2, -1)]:
		t.check(even.start_of(tile) == Vector2(tile) * 32.0 and even.size_of(tile) == Vector2(32.0, 32.0)
				and even.middle_of(tile) == (Vector2(tile) + Vector2(0.5, 0.5)) * 32.0,
				"tile %s of the even grid starts at 32 times its number" % tile)
	t.check(even.tile_at(Vector2(95.9, 96.0)) == Vector2i(2, 3) and even.tile_at(Vector2(-0.1, -32.1)) == Vector2i(-1, -2),
			"a place in the even grid is its coordinates divided by 32 and floored, both ways round the origin")

func _test_a_tile_is_where_its_column_and_row_put_it(t: TestRunner) -> void:
	var grid := _uneven()
	t.check(grid.start_of(Vector2i(2, 3)) == Vector2(80.0, 120.0) and grid.size_of(Vector2i(2, 3)) == Vector2(44.0, 48.0),
			"tile (2, 3) starts at (80, 120) and is 44 by 48: %s %s" % [grid.start_of(Vector2i(2, 3)), grid.size_of(Vector2i(2, 3))])
	t.check(grid.middle_of(Vector2i(2, 3)) == Vector2(102.0, 144.0), "its middle is (102, 144): %s" % grid.middle_of(Vector2i(2, 3)))
	t.check(grid.start_of(Vector2i(8, 7)) == Vector2(320.0, 272.0) and grid.size_of(Vector2i(8, 7)) == Vector2(40.0, 36.0),
			"the patterns come round: tile (8, 7) is the first of both again, at (320, 272)")

func _test_a_place_is_in_the_tile_whose_ground_holds_it(t: TestRunner) -> void:
	var grid := _uneven()
	for column in range(-9, 18):
		for row in range(-8, 15):
			var tile := Vector2i(column, row)
			var low := grid.start_of(tile)
			var high := low + grid.size_of(tile)
			t.check(grid.tile_at(low) == tile and grid.tile_at(grid.middle_of(tile)) == tile
					and grid.tile_at(high - Vector2(0.01, 0.01)) == tile
					and grid.tile_at(high) == tile + Vector2i.ONE,
					"tile %s holds its own corner, middle and last place, and its far corner is the next one's" % tile)

func _test_a_rect_of_tiles_covers_the_ground_of_its_tiles(t: TestRunner) -> void:
	var grid := _uneven()
	t.check(grid.rect_of(Rect2i(1, 2, 3, 2)) == Rect2(Vector2(40.0, 72.0), Vector2(124.0, 96.0)),
			"three columns of 40, 44 and 40 and two rows of 48 and 48: %s" % grid.rect_of(Rect2i(1, 2, 3, 2)))
	t.check(grid.rect_of(Rect2i(5, 4, 0, 0)) == Rect2(Vector2(208.0, 168.0), Vector2.ZERO), "no tiles cover no ground")
	t.check(TileGrid.even().rect_of(Rect2i(2, 3, 4, 5)) == Rect2(Vector2(64.0, 96.0), Vector2(128.0, 160.0)),
			"on the even grid a rect of tiles is the rect times 32")

func _test_each_axis_is_asked_by_its_direction(t: TestRunner) -> void:
	var grid := _uneven()
	t.check(grid.axis(false) == grid.columns() and grid.axis(true) == grid.rows(), "x is the columns' axis and y the rows'")
	t.check(grid.axis(false).start_of(3) == 124.0 and grid.axis(true).start_of(3) == 120.0,
			"column 3 starts at 124, row 3 at 120")
