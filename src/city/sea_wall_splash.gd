class_name SeaWallSplash
extends Node2D
## The south water risen up the foot of the sea wall's face, its splash and the stone they wetted: over each wall cell that has open
## water directly south of it, a strip of the harbor's live picture (`HarborWater`) in the same world coordinates as the water below, so
## that the whole water rises, blue and white together *(2026-12-20: "only the white part actually goes up instead of the entirety")*, and
## the strips of neighbouring regions meet without a seam. The picture carries the motion and the clock, so a strip is drawn
## once and the splash holds still when the city clock pauses.
##
## A child of the region that lays the wall (`SceneryRegion`), so it draws over the wall's tile, under the
## bridge and under the guard rail and lanterns, which stand in the entities' layer. It stands
## over no wall cell without water south of it, so only the bridge's columns have none: the wall
## and the water run the map's full width, and the splash continues under the grass and forest
## bands at the corners.

## The sea-wall cells the strip stands over, all in one row.
var _cells: Array[Vector2i] = []
## Where every tile lies, handed in by `configure()`.
var _grid: TileGrid
## The water that rises, handed in by `use_water()`.
var _water: HarborWater
## What the strips are laid through, handed in by `draw_through()`.
var _drawer: SceneryDrawer

func _init() -> void:
	name = "SeaWallSplash"
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

## Hands in the water that rises up the wall, before `configure()` says where the wall is.
func use_water(water: HarborWater) -> void:
	_water = water
	material = water.laying()

## Hands in what the strips are laid through, before the splash enters the tree.
func draw_through(through: SceneryDrawer) -> void:
	_drawer = through

## Stands the strip over `wall_cells`, which lie in the row of `grid` that ends at the water's foot.
func configure(wall_cells: Array[Vector2i], grid: TileGrid) -> void:
	_grid = grid
	if _cells != wall_cells:
		_cells.assign(wall_cells)
	queue_redraw()

## The sea-wall cells the strip stands over.
func wall_cells() -> Array[Vector2i]:
	return _cells

func _draw() -> void:
	for tile in _cells:
		var strip := Rect2(_grid.start_of(tile).x, _water.foot() - HarborWater.UP, _grid.size_of(tile).x, HarborWater.UP)
		_drawer.draw(self, _water.picture(), strip, _water.stone_region_for(strip))
		_drawer.draw(self, _water.picture(), strip, _water.region_for(strip))
