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

## Across a row of ground tiles of every width a street gives (32 to 48 px) on both sides of the origin, wide
## enough to cross the water tile's edge more than once: every piece of a tile's rectangle takes a region
## inside the tile of the piece's own size, the pieces of one rectangle fill it with nothing laid twice, the
## rectangle beside takes the texels beside them or wraps from the tile's far edge to its near one, and a
## piece a whole tile away takes the same region.
func _test_cells_meet_without_a_seam(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	var side := float(tile.size.x)
	var bounds := Rect2(Vector2.ZERO, Vector2(side, side))
	var widths: Array[float] = [32.0, 36.0, 40.0, 44.0, 48.0, 32.0, 32.0]
	var asked := 0
	var inside := true
	var fills := true
	var meets := true
	var repeats := true
	var cut := false
	var at := -2.0 * side
	var last_end := -1.0
	var index := 0
	while at < 2.0 * side:
		var rect := Rect2(at, 100.0, widths[index % widths.size()], 36.0)
		var pieces := tile.pieces_of(rect)
		var area := 0.0
		for piece in pieces:
			var region := tile.region_for(piece)
			asked += 1
			area += piece.size.x * piece.size.y
			inside = inside and bounds.encloses(region) and region.size == piece.size
			repeats = repeats and tile.region_for(Rect2(piece.position + Vector2(side, -side), piece.size)) == region
		fills = fills and is_equal_approx(area, rect.size.x * rect.size.y)
		cut = cut or pieces.size() > 1
		var first := tile.region_for(pieces[0])
		if last_end >= 0.0:
			meets = meets and (first.position.x == last_end or (last_end == side and first.position.x == 0.0))
		last_end = tile.region_for(pieces[-1]).end.x
		at += rect.size.x
		index += 1
	t.check(asked > 4 * widths.size(), "there were pieces to ask (%d)" % asked)
	t.check(cut, "a tile that straddles the water tile's edge is cut, so the check is not vacuous")
	t.check(inside, "every piece's region lies inside the tile and is the piece's size")
	t.check(fills, "the pieces of a tile's rectangle fill it with nothing laid twice")
	t.check(meets, "the tile to the east takes the texels to the east, wrapping at the edge")
	t.check(repeats, "a piece a whole tile away takes the same region")
	tile.free()
