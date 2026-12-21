class_name SeaWallSplash
extends Node2D
## The south water risen up the foot of the sea wall's face: over each wall cell that has open water
## directly south of it, a strip (`REACH`) in which every Voronoi cell of the water that meets the wall goes
## on up it as one region, the water's blue inside the water's white outline *(2026-12-20: "only the
## white part actually goes up instead of the entirety")*. A region is an arch over its cell, as high as the
## cell is wide along the wall up to `REACH`, so it swells, sinks and slides as the cell drifts.
##
## It is read off the south water's own tile in the same world coordinates as the water below
## (`assets/shaders/sea_wall_splash.gdshader`), so the outlines carry up the wall without a seam. Only the
## strip runs a shader, over its few rows, never the water's pixels; the tile carries the motion and
## the clock, so the splash holds still when the city clock pauses.
##
## A child of the region that lays the wall (`SceneryRegion`), so it draws over the wall's tile, under the
## bridge and under the guard rail and lanterns, which stand in the entities' layer. It stands
## over no wall cell without water south of it, so only the bridge's columns have none: the wall
## and the water run the map's full width, and the splash continues under the grass and forest
## bands at the corners.

const SPLASH_SHADER: Shader = preload("res://assets/shaders/sea_wall_splash.gdshader")
## World pixels above the wall's foot that the highest region climbs, its outline included: an
## eighth of a ground cell *(2026-12-04: "white should be allowed at the highest point (eg 1/8 of a tile
## up)")*.
const REACH := Tuning.TILE_SIZE / 8.0
## How wide a cell is along the wall, in world pixels, when its region climbs the whole `REACH`; a narrower
## one climbs in proportion. The spacing of the water's cells, so an ordinary cell climbs most of the way,
## a wide one all of it, and a sliver barely leaves the water.
const FULL_WIDTH := SouthWaterTile.CELL_SIZE

## The sea-wall cells the strip stands over, all in one row.
var _cells: Array[Vector2i] = []
## Where every tile lies, handed in by `configure()`: the foot of a wall cell is where its rectangle ends.
var _grid: TileGrid
## What the strips are filled through, handed in by `draw_through()`.
var _drawer: SceneryDrawer

func _init() -> void:
	name = "SeaWallSplash"
	material = _splash_material()

## Hands in the tile the splash reads, whose texture the shader samples.
func use_tile(tile: SouthWaterTile) -> void:
	(material as ShaderMaterial).set_shader_parameter("lines", tile.get_texture())
	queue_redraw()

## Hands in what the strips are filled through, before the splash enters the tree.
func draw_through(through: SceneryDrawer) -> void:
	_drawer = through

## Stands the strip over `wall_cells`, which lie in one row of `grid`. The shader reads the water at the
## foot of the row, so it is told where the row lies.
func configure(wall_cells: Array[Vector2i], grid: TileGrid) -> void:
	_grid = grid
	if _cells != wall_cells:
		_cells.assign(wall_cells)
	if not _cells.is_empty():
		var row := grid.rect_of(Rect2i(_cells[0], Vector2i.ONE))
		(material as ShaderMaterial).set_shader_parameter("row_top", row.position.y)
		(material as ShaderMaterial).set_shader_parameter("row_height", row.size.y)
	queue_redraw()

## The sea-wall cells the strip stands over.
func wall_cells() -> Array[Vector2i]:
	return _cells

## The strip over wall cell `tile`'s foot, in world pixels.
func _strip_for(tile: Vector2i) -> Rect2:
	var rect := _grid.rect_of(Rect2i(tile, Vector2i.ONE))
	return Rect2(rect.position.x, rect.end.y - REACH, rect.size.x, REACH)

func _draw() -> void:
	for tile in _cells:
		_drawer.fill(self, _strip_for(tile), Color.WHITE)

## The shader's material, its colours and its outline's width the water's own, so a region and the
## cell it rises from are one drawing.
static func _splash_material() -> ShaderMaterial:
	var splash := ShaderMaterial.new()
	splash.shader = SPLASH_SHADER
	var base := SouthWaterTile.BASE_COLOR
	var line := SouthWaterTile.LINE_COLOR
	splash.set_shader_parameter("tile_side", float(SouthWaterTile.side()))
	splash.set_shader_parameter("reach", REACH)
	splash.set_shader_parameter("full_width", FULL_WIDTH)
	splash.set_shader_parameter("line_width", SouthWaterTile.LINE_WIDTH)
	splash.set_shader_parameter("base_color", base)
	splash.set_shader_parameter("crest_color", Color(base.lerp(line, line.a), 1.0))
	return splash
