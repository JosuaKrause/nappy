class_name SceneryWater
extends Node2D
## The unreachable south water, kept out of the ground's still pictures: a region's open-water cells,
## from the foot of the sea wall south (the wall's own row, `GroundTiles.BULKHEAD`, holds none),
## drawn on a surface of its own, a child of the region (`SceneryRegion`). Each cell is drawn from the
## harbor's live picture (`HarborWater`), from the place in it the cell covers in the
## world, so the surfaces the ground streams in chunk by chunk meet without a seam and move as one.
## The picture carries the motion and its clock, so a surface draws its cells once and is never drawn
## again for the water to move.

var cells: Array[Vector2i] = []
## Where every tile lies, handed in by `configure()`: the rectangle each cell is drawn into.
var _grid: TileGrid
## The water the cells are drawn from, handed in by `use_water()` (the ground does, before the
## surface is added). A surface handed none draws nothing.
var _water: HarborWater = null

func _init() -> void:
	# Repeat, so a cell runs over the picture's end into its start, its neighbour in the world;
	# linear, as the picture is drawn a texel a world pixel and magnified on screen.
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

## Hands in the water the cells are drawn from.
func use_water(water: HarborWater) -> void:
	_water = water
	material = water.laying()
	queue_redraw()

func configure(water_cells: Array[Vector2i], grid: TileGrid) -> void:
	_grid = grid
	if cells != water_cells:
		cells.assign(water_cells)
	queue_redraw()

func _draw() -> void:
	if _water == null:
		return
	for tile in cells:
		var rect := Rect2(_grid.start_of(tile), _grid.size_of(tile))
		# Past the picture's end, which only a view that is not hers reaches, the water lies the other way up and so on, so that it goes
		# on without an edge.
		var band := floori((rect.position.y - _water.foot()) / HarborWater.DEEP)
		while rect.has_area():
			var top := _water.foot() + band * HarborWater.DEEP
			var piece := Rect2(rect.position, Vector2(rect.size.x, minf(rect.end.y, top + HarborWater.DEEP) - rect.position.y))
			_lay(piece, top, band % 2 == 1)
			rect = Rect2(rect.position.x, piece.end.y, rect.size.x, rect.end.y - piece.end.y)
			band += 1

## Lays `piece` of the band of water that begins at `top`, upside down if `turned`.
func _lay(piece: Rect2, top: float, turned: bool) -> void:
	var in_picture := Rect2(piece.position.x, _water.foot() + piece.position.y - top, piece.size.x, piece.size.y)
	if turned:
		in_picture.position.y = _water.foot() + top + HarborWater.DEEP - piece.end.y
		draw_set_transform(Vector2(0.0, piece.position.y + piece.end.y), 0.0, Vector2(1.0, -1.0))
	# Unclipped, so the filter reads across the cell's edge into the texels beside it.
	draw_texture_rect_region(_water.picture(), piece, _water.region_for(in_picture), Color.WHITE, false, false)
	if turned:
		draw_set_transform(Vector2.ZERO)
