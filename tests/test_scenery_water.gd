extends RefCounted
## `SceneryWater`, the surface that draws a region's open-water cells: each cell's own rectangle on the map's grid is drawn from the place
## in the harbor's picture that it covers in the world, and past the picture's southern end, which only a view that is not hers reaches,
## from the picture the other way up, so that the water goes on without an edge. The surface lays its pieces straight on its canvas, so what
## is read is what it asks of the water it is handed (`use_water()`).

## The harbor's water, keeping what a surface asks of it.
class AskedWater extends HarborWater:
	var asked: Array[Rect2] = []

	## Overrides HarborWater.region_for.
	func region_for(piece: Rect2) -> Rect2:
		asked.append(piece)
		return super(piece)

func run(t: TestRunner) -> void:
	await _test_a_cell_is_drawn_from_its_place(t)

func _test_a_cell_is_drawn_from_its_place(t: TestRunner) -> void:
	# Columns of 40 px and rows of 36, the water's first row being row 3: the picture's end, 200 px down, lies inside row 8.
	var grid := TileGrid.new(TileAxis.new([40] as Array[int]), TileAxis.new([36] as Array[int]))
	var foot := 108.0
	var water := AskedWater.new(foot)
	t.add_child(water)
	var surface := SceneryWater.new()
	surface.use_water(water)
	surface.configure([Vector2i(2, 3), Vector2i(-1, 4), Vector2i(2, 8), Vector2i(2, 9)] as Array[Vector2i], grid)
	t.add_child(surface)
	await t.get_tree().process_frame
	var end := foot + HarborWater.DEEP
	var expected: Array[Rect2] = [Rect2(80.0, 108.0, 40.0, 36.0), Rect2(-40.0, 144.0, 40.0, 36.0),
			Rect2(80.0, 288.0, 40.0, end - 288.0), Rect2(80.0, end - (324.0 - end), 40.0, 324.0 - end),
			Rect2(80.0, end - (360.0 - end), 40.0, 36.0)]
	t.check(water.asked == expected, "each cell is drawn from where it lies, cut at the picture's end and turned past it (%s)" % [water.asked])
	var region := water.region_for(Rect2(-40.0, 144.0, 40.0, 36.0))
	t.check(region == Rect2(HarborWater.AROUND - 40.0, HarborWater.UP + 36.0, 40.0, 36.0),
			"west of the world's edge the picture comes round (%s)" % region)
	surface.free()
	water.free()
