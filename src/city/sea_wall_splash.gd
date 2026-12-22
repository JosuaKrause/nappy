class_name SeaWallSplash
extends Node2D
## The south water risen up the foot of the sea wall's face: over each wall cell that has open water
## directly south of it, a strip as high as the water and its splash go (`SeaWallWater`). It draws the water's
## own tile in the same world coordinates as the water below, as far up as the one picture of the risen water says
## (`SouthWaterTile.risen_from()`, `assets/shaders/sea_wall_splash.gdshader`), so the water's cells run on up the
## wall, blue and white together *(2026-12-20: "only the white part actually goes up instead of the entirety")*, and
## the strips of neighbouring regions meet without a seam. The picture carries the motion and the clock, so a strip is drawn
## once and the splash holds still when the city clock pauses.
##
## A child of the region that lays the wall (`SceneryRegion`), so it draws over the wall's tile, under the
## bridge and under the guard rail and lanterns, which stand in the entities' layer. It stands
## over no wall cell without water south of it, so only the bridge's columns have none: the wall
## and the water run the map's full width, and the splash continues under the grass and forest
## bands at the corners.

const SPLASH_SHADER: Shader = preload("res://assets/shaders/sea_wall_splash.gdshader")

## The sea-wall cells the strip stands over, all in one row.
var _cells: Array[Vector2i] = []
## Where every tile lies, handed in by `configure()`: the foot of a wall cell is where its rectangle ends.
var _grid: TileGrid
## The water that rises, handed in by `use_tile()`.
var _tile: SouthWaterTile
## What the strips are filled through, handed in by `draw_through()`.
var _drawer: SceneryDrawer

func _init() -> void:
	name = "SeaWallSplash"
	var splash := ShaderMaterial.new()
	splash.shader = SPLASH_SHADER
	material = splash

## A material for each shader the wall's water is drawn with, the strips' and its pictures', for the boot's warm pass
## to draw once (`Main`): they are first needed as she walks toward the shore, where compiling them stops the game.
static func warm_materials() -> Array[ShaderMaterial]:
	var warm: Array[ShaderMaterial] = []
	for shader: Shader in [SPLASH_SHADER, SeaWallWater.RISEN_SHADER, SeaWallWater.NOW_SHADER,
			SeaWallWater.CLEAR_SHADER, SeaWallWater.TOUCH_SHADER, SeaWallWater.MARK_SHADER]:
		var drawing := ShaderMaterial.new()
		drawing.shader = shader
		warm.append(drawing)
	return warm

## Hands in the water that rises up the wall, before `configure()` says where the wall is.
func use_tile(tile: SouthWaterTile) -> void:
	_tile = tile

## Hands in what the strips are filled through, before the splash enters the tree.
func draw_through(through: SceneryDrawer) -> void:
	_drawer = through

## Stands the strip over `wall_cells`, which lie in one row of `grid`, and reads the water risen from that
## row's foot.
func configure(wall_cells: Array[Vector2i], grid: TileGrid) -> void:
	_grid = grid
	if _cells != wall_cells:
		_cells.assign(wall_cells)
	if not _cells.is_empty():
		var foot := grid.rect_of(Rect2i(_cells[0], Vector2i.ONE)).end.y
		var risen := _tile.risen_from(foot)
		var splash := material as ShaderMaterial
		splash.set_shader_parameter("water", _tile.get_texture())
		splash.set_shader_parameter("water_size", SouthWaterTile.period())
		splash.set_shader_parameter("base_color", SouthWaterTile.BASE_COLOR)
		splash.set_shader_parameter("line_color", SouthWaterTile.LINE_COLOR)
		splash.set_shader_parameter("wall_water", risen.get_texture())
		splash.set_shader_parameter("picture_size", Vector2(risen.size))
		splash.set_shader_parameter("foot", foot)
		splash.set_shader_parameter("foot_row", SeaWallWater.foot_row())
	queue_redraw()

## The sea-wall cells the strip stands over.
func wall_cells() -> Array[Vector2i]:
	return _cells

## The strip over wall cell `tile`'s foot, in world pixels.
func _strip_for(tile: Vector2i) -> Rect2:
	var rect := _grid.rect_of(Rect2i(tile, Vector2i.ONE))
	var high := SeaWallWater.REACH + SeaWallWater.SPLASH_MOST
	return Rect2(rect.position.x, rect.end.y - high, rect.size.x, high)

func _draw() -> void:
	for tile in _cells:
		_drawer.fill(self, _strip_for(tile), Color.WHITE)
