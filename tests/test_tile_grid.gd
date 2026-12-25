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
	_test_a_count_of_tiles_is_the_px_they_add_up_to(t)
	_test_the_first_tile_beyond_a_rect_is_the_one_outside_it_on_every_side(t)
	_test_a_shape_covers_the_tiles_of_the_grid_it_is_handed(t)
	_test_a_reach_covers_every_tile_within_it_whatever_their_size(t)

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

func _test_a_count_of_tiles_is_the_px_they_add_up_to(t: TestRunner) -> void:
	var grid := _uneven()
	# Columns start at 0, 40, 80, 124, 164, 208, 248, 288 and again at 320; rows at 0, 36, 72, 120, 168, 204, 240, 272.
	t.check(grid.span_from(Vector2(100.0, 0.0), false, 2) == 84.0 and grid.span_from(Vector2(100.0, 0.0), false, 1) == 44.0,
			"two tiles on from a place in column 2 is 44 and 40: 84 px, and one is the 44 of its own tile")
	t.check(grid.span_from(Vector2(100.0, 0.0), false, -2) == -80.0 and grid.span_from(Vector2(100.0, 0.0), false, -1) == -40.0,
			"two tiles back from a place in column 2 is the 40 and 40 before it")
	t.check(grid.span_from(Vector2(300.0, 0.0), false, 3) == 112.0,
			"three tiles on from the last column of a period run over the seam: 32, 40 and 40 px")
	t.check(grid.span_from(Vector2(0.0, 150.0), true, 2) == 84.0 and grid.span_from(Vector2(0.0, 150.0), true, -3) == -120.0,
			"along y the rows count: 48 and 36 on from row 3, and 36 + 36 + 48 back")
	t.check(grid.span_from(Vector2(0.0, 150.0), true, 0) == 0.0 and grid.span_from(Vector2(-10.0, -10.0), false, -1) == -40.0,
			"no tiles is no px, and a count back past the origin is the pattern's last tile and the one before it")

## A park's cordon steps out of its park by the first tile beyond it, which is not the tile its line stands in: asked of the
## rect of columns 3 and 4 and rows 2 and 3, where the four tiles beyond are 44, 40, 36 and 36 px wide or high and the two
## tiles inside it on the south and east sides, which the step of a tile out of the park's own tile would take, 48 and 44.
func _test_the_first_tile_beyond_a_rect_is_the_one_outside_it_on_every_side(t: TestRunner) -> void:
	var grid := _uneven()
	var park := Rect2i(3, 2, 2, 2)
	t.check(grid.size_beyond(park, Vector2i.LEFT) == 44.0, "west of columns 3 and 4 is column 2, 44 px")
	t.check(grid.size_beyond(park, Vector2i.RIGHT) == 40.0, "east of them is column 5, 40 px and not column 4's 44")
	t.check(grid.size_beyond(park, Vector2i.UP) == 36.0, "north of rows 2 and 3 is row 1, 36 px")
	t.check(grid.size_beyond(park, Vector2i.DOWN) == 36.0, "south of them is row 4, 36 px and not row 3's 48")
	var even := TileGrid.even()
	for outward: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		t.check(even.size_beyond(park, outward) == 32.0, "on the even grid every side is one tile of 32 px (%s)" % outward)

func _test_a_shape_covers_the_tiles_of_the_grid_it_is_handed(t: TestRunner) -> void:
	var uneven := _uneven()
	var even := TileGrid.even()
	var shape := GroundShape.rect(Vector2(50.0, 40.0))
	var at := uneven.middle_of(Vector2i(2, 3))
	var found := shape.tiles_under(uneven, at)
	found.sort()
	var expected: Array[Vector2i] = [Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)]
	t.check(found == expected, "a body 100 by 80 px at the middle of tile (2, 3) of tiles of 36 to 48 px covers %s" % [found])
	t.check(shape.tiles_under(even, at) != found, "the even grid names other tiles for the same body")
	t.check(found[0] == uneven.tile_at(at) or found.has(uneven.tile_at(at)),
			"the tile the middle of the body stands on is one of them")

## **No tile whose middle lies within a reach is left out of the count of tiles it covers**, on tiles of 32 px and on
## smaller and uneven ones, where the reach over 32 would stop short: 280 px are nine tiles of 32 and ten of 28.
func _test_a_reach_covers_every_tile_within_it_whatever_their_size(t: TestRunner) -> void:
	var small := TileGrid.new(TileAxis.new([40, 28, 28, 28] as Array[int]), TileAxis.new([48] as Array[int]))
	t.check(small.least_tile() == 28.0 and small.most_tiles_in(280.0) == 10 and TileGrid.even().most_tiles_in(280.0) == 9,
			"the count is the smallest tile's")
	for grid: TileGrid in [TileGrid.even(), small, _uneven()]:
		for reach: float in [20.0, 100.0, 280.0]:
			for column in 8:
				var middle := grid.middle_of(Vector2i(column, 0)).x
				var beyond := grid.most_tiles_in(reach) + 1
				t.check(absf(grid.middle_of(Vector2i(column + beyond, 0)).x - middle) > reach
						and absf(grid.middle_of(Vector2i(column - beyond, 0)).x - middle) > reach,
						"the first tile past the count lies past %.0f px of column %d" % [reach, column])
