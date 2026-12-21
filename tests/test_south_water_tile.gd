extends RefCounted
## The south water's one live tile (`SouthWaterTile`): that the square it draws is seamless, and
## that the place each ground cell takes its picture from makes the cells, and the chunks the ground
## streams in, meet without a seam. Which cells of a city are water is
## `tests/test_city_ground_water.gd`'s; the tile's clock and its drawing while water stands are the
## ground's, in `tests/test_scenery_residency.gd`.

func run(t: TestRunner) -> void:
	_test_the_square_wraps(t)
	_test_cells_meet_without_a_seam(t)

## The shader's centroids repeat every `wrap_cells` cells of `cell_size` pixels; the square is
## seamless only when that period is its side.
func _test_the_square_wraps(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	var lines := (tile.get_child(0) as CanvasItem).material as ShaderMaterial
	var period := float(lines.get_shader_parameter("cell_size")) \
			* int(lines.get_shader_parameter("wrap_cells"))
	t.check(is_equal_approx(period, float(tile.size.x)) and tile.size.x == tile.size.y,
			"the tile's side is the period its centroids repeat at (%.1f, %s)" % [period, tile.size])
	tile.free()

## Over a block of ground tiles of every width and depth a street gives (32 to 48 px), on both sides of the
## origin and wide and deep enough to cross the water tile's edge more than once each way: every piece of a
## tile's rectangle takes a region inside the tile of the piece's own size, the pieces of one rectangle fill
## it with nothing laid twice, the rectangle to the east and the one to the south each take the texels beside
## it or wrap from the tile's far edge to its near one, and a piece a whole tile away takes the same region.
func _test_cells_meet_without_a_seam(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	var side := float(tile.size.x)
	var bounds := Rect2(Vector2.ZERO, Vector2(side, side))
	var sizes: Array[float] = [32.0, 36.0, 40.0, 44.0, 48.0, 32.0, 32.0]
	var lines := PackedFloat64Array([-1.5 * side - 20.0])
	while lines[-1] < 1.5 * side:
		lines.append(lines[-1] + sizes[(lines.size() - 1) % sizes.size()])
	var asked := 0
	var cut_across := 0
	var cut_down := 0
	var inside := true
	var fills := true
	var east_meets := true
	var south_meets := true
	var repeats := true
	for row in lines.size() - 2:
		for column in lines.size() - 2:
			var at := Vector2(lines[column], lines[row])
			var rect := Rect2(at, Vector2(lines[column + 1], lines[row + 1]) - at)
			var pieces := tile.pieces_of(rect)
			var area := 0.0
			for piece in pieces:
				var region := tile.region_for(piece)
				asked += 1
				area += piece.size.x * piece.size.y
				inside = inside and rect.encloses(piece) and bounds.encloses(region) and region.size == piece.size
				repeats = repeats and tile.region_for(Rect2(piece.position + Vector2(side, -side), piece.size)) == region
			fills = fills and is_equal_approx(area, rect.size.x * rect.size.y)
			var first := tile.region_for(pieces[0])
			var last := tile.region_for(pieces[-1])
			cut_across += int(pieces[-1].position.x != pieces[0].position.x)
			cut_down += int(pieces[-1].position.y != pieces[0].position.y)
			var east := tile.region_for(tile.pieces_of(Rect2(rect.end.x, at.y, 32.0, rect.size.y))[0])
			east_meets = east_meets and _follows(last.end.x, east.position.x, side) and east.position.y == first.position.y
			var south := tile.region_for(tile.pieces_of(Rect2(at.x, rect.end.y, rect.size.x, 32.0))[0])
			south_meets = south_meets and _follows(last.end.y, south.position.y, side) and south.position.x == first.position.x
	t.check(asked > sizes.size() * sizes.size(), "there were pieces to ask (%d)" % asked)
	t.check(cut_across > 0 and cut_down > 0, "tiles straddle the water tile's edge both ways (%d, %d), so the"
			% [cut_across, cut_down] + " check is not vacuous")
	t.check(inside, "every piece's region lies inside the tile and is the piece's size")
	t.check(fills, "the pieces of a tile's rectangle fill it with nothing laid twice")
	t.check(east_meets, "the tile to the east takes the texels to the east, wrapping at the edge")
	t.check(south_meets, "the tile to the south takes the texels to the south, wrapping at the edge")
	t.check(repeats, "a piece a whole tile away takes the same region")
	tile.free()

## Whether a region starting at `start` takes the texels right after one that ended at `end`.
func _follows(end: float, start: float, side: float) -> bool:
	return start == end or (end == side and start == 0.0)
