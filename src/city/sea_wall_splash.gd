class_name SeaWallSplash
extends Node2D
## The water's white splashed a little way up the sea wall's face: over the foot of each wall
## cell that has open water directly south of it, a strip as high as a full-white outline reaches
## (`REACH`, an eighth of a ground cell), drawn from the south water's own tile in the same world
## coordinates as the water below (`assets/shaders/sea_wall_splash.gdshader`), so the outlines
## carry up the wall without a seam and the white flickers as they drift. Only the strip runs a
## shader, over its few rows, never the water's pixels; the tile carries the motion and the
## clock, so the splash holds still when the city clock pauses.
##
## A child of the chunk's TileMap that lays the wall, so it draws over the wall's tile, under the
## bridge and under the guard rail and lanterns, which stand in the entities' layer. It stands
## over no wall cell without water south of it, so only the bridge's columns have none: the wall
## and the water run the map's full width, and the splash continues under the grass and forest
## bands at the corners.

const SPLASH_SHADER: Shader = preload("res://assets/shaders/sea_wall_splash.gdshader")
## World pixels above the wall's foot that full white reaches: an eighth of a ground cell
## *(2026-12-04: "white should be allowed at the highest point (eg 1/8 of a tile up)")*.
const REACH := Tuning.TILE_SIZE / 8.0

## The sea-wall cells the strip stands over.
var _cells: Array[Vector2i] = []

func _init() -> void:
	name = "SeaWallSplash"
	material = _splash_material()

## Hands in the tile the splash reads, whose texture the shader samples.
func use_tile(tile: SouthWaterTile) -> void:
	(material as ShaderMaterial).set_shader_parameter("lines", tile.get_texture())
	queue_redraw()

func configure(wall_cells: Array[Vector2i]) -> void:
	if _cells != wall_cells:
		_cells.assign(wall_cells)
	queue_redraw()

## The sea-wall cells the strip stands over.
func wall_cells() -> Array[Vector2i]:
	return _cells

## The strip over wall cell `tile`'s foot, in world pixels.
static func _strip_for(tile: Vector2i) -> Rect2:
	var foot := float(tile.y + 1) * Tuning.TILE_SIZE
	return Rect2(Vector2(float(tile.x) * Tuning.TILE_SIZE, foot - REACH),
			Vector2(Tuning.TILE_SIZE, REACH))

func _draw() -> void:
	for tile in _cells:
		draw_rect(_strip_for(tile), Color.WHITE)

## The shader's material, its whiteness range taken from the water's own colours so the two never
## disagree about what white is.
static func _splash_material() -> ShaderMaterial:
	var splash := ShaderMaterial.new()
	splash.shader = SPLASH_SHADER
	var base := SouthWaterTile.BASE_COLOR
	var line := SouthWaterTile.LINE_COLOR
	splash.set_shader_parameter("tile_side", float(SouthWaterTile.side()))
	splash.set_shader_parameter("cell_size", float(Tuning.TILE_SIZE))
	splash.set_shader_parameter("reach", REACH)
	splash.set_shader_parameter("base_red", base.r)
	splash.set_shader_parameter("line_red", lerpf(base.r, line.r, line.a))
	splash.set_shader_parameter("splash_color", line)
	return splash
