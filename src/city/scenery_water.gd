class_name SceneryWater
extends Node2D
## The unreachable south water, kept out of the ground's still pictures: a region's open-water cells,
## from the foot of the sea wall south (the wall's own row, `GroundTiles.BULKHEAD`, holds none),
## drawn on a surface of its own, a child of the region (`SceneryRegion`). Each cell is drawn from the south
## water's one live tile (`SouthWaterTile`), from the place in the tile the cell covers in the
## world, so the surfaces the ground streams in chunk by chunk meet without a seam and move as one.
## The tile carries the motion and its clock, so a surface draws its cells once and is never drawn
## again for the water to move.

var cells: Array[Vector2i] = []
## Where every tile lies, handed in by `configure()`: the rectangle each cell is drawn into.
var _grid: TileGrid
## The tile the cells are drawn from, handed in by `use_tile()` (the ground does, before the
## surface is added). A surface handed none draws nothing.
var _tile: SouthWaterTile = null

func _init() -> void:
	# Repeat, so a texel sampled at the tile's edge blends with the other edge's, its neighbour in
	# the world; linear, as the tile is drawn a texel a world pixel and magnified on screen.
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

## Hands in the tile the cells are drawn from.
func use_tile(tile: SouthWaterTile) -> void:
	_tile = tile
	queue_redraw()

func configure(water_cells: Array[Vector2i], grid: TileGrid) -> void:
	_grid = grid
	if cells != water_cells:
		cells.assign(water_cells)
	queue_redraw()

func _draw() -> void:
	if _tile == null:
		return
	var picture := _tile.get_texture()
	for tile in cells:
		# Unclipped, so the filter reads across the region's edge into the texels beside it. A tile
		# that straddles the water tile's own edge is drawn in parts, each from the texels it covers.
		for piece in _tile.pieces_of(Rect2(_grid.start_of(tile), _grid.size_of(tile))):
			draw_texture_rect_region(picture, piece, _tile.region_for(piece), Color.WHITE, false, false)
