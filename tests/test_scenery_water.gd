extends RefCounted
## `SceneryWater`, the surface that draws a region's open-water cells: each cell's own rectangle on the map's grid is
## cut where it crosses the edge of the south water's tile, and each part is drawn from the part of that tile it
## covers. The surface lays its parts straight on its canvas, so what is read is what it asks of the tile it is
## handed (`use_tile()`); that the parts and regions the tile answers meet with no seam is
## `tests/test_south_water_tile.gd`'s.

## The south water's tile, keeping what a surface asks of it.
class AskedTile extends SouthWaterTile:
	var cut: Array[Rect2] = []
	var drawn: Array[Rect2] = []

	## Overrides SouthWaterTile.pieces_of.
	func pieces_of(rect: Rect2) -> Array[Rect2]:
		cut.append(rect)
		return super(rect)

	## Overrides SouthWaterTile.region_for.
	func region_for(piece: Rect2) -> Rect2:
		drawn.append(piece)
		return super(piece)

func run(t: TestRunner) -> void:
	await _test_a_cell_is_drawn_in_the_parts_its_rectangle_is_cut_into(t)

func _test_a_cell_is_drawn_in_the_parts_its_rectangle_is_cut_into(t: TestRunner) -> void:
	# Columns of 40 px and rows of 36: the water tile's edge at 384 px lies inside column 9 and row 10.
	var grid := TileGrid.new(TileAxis.new([40] as Array[int]), TileAxis.new([36] as Array[int]))
	var cells: Array[Vector2i] = [Vector2i(2, 3), Vector2i(9, 3), Vector2i(9, 10)]
	var tile := AskedTile.new()
	t.add_child(tile)
	var water := SceneryWater.new()
	water.use_tile(tile)
	water.configure(cells, grid)
	t.add_child(water)
	await t.get_tree().process_frame
	var rects: Array[Rect2] = []
	for cell in cells:
		rects.append(grid.rect_of(Rect2i(cell, Vector2i.ONE)))
	t.check(tile.cut == rects, "each cell's own rectangle is what is cut (%s)" % [tile.cut])
	var side := float(SouthWaterTile.side())
	var expected: Array[Rect2] = [rects[0],
			Rect2(360.0, 108.0, side - 360.0, 36.0), Rect2(side, 108.0, 400.0 - side, 36.0),
			Rect2(360.0, 360.0, side - 360.0, side - 360.0), Rect2(side, 360.0, 400.0 - side, side - 360.0),
			Rect2(360.0, side, side - 360.0, 396.0 - side), Rect2(side, side, 400.0 - side, 396.0 - side)]
	t.check(tile.drawn == expected, "and it is drawn in those parts: one, two across the tile's edge and four over"
			+ " its corner (%s)" % [tile.drawn])
	water.free()
	tile.free()
