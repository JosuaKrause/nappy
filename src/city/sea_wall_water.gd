class_name SeaWallWater
extends SubViewport
## The south water risen up the foot of the sea wall, as one live picture a repeat of the water's tile wide: the
## tile's own cells and outlines gone on north of the waterline *(2026-12-21: "the shapes should come from the
## voronoi")*, squeezed into the wall's foot (`assets/shaders/sea_wall_water.gdshader`). Which cells are water
## follows from where the waterline crosses the pattern, so it holds for a wall at any place. A slow swell along the
## wall lifts and lowers them, white foam grows on each peak of the edge while it climbs, and the stone is wet
## for a moment where the water has stood.
##
## The foam and the wet stone are read off the edge's own last seconds, which a second, smaller picture holds
## (`assets/shaders/sea_wall_edge.gdshader`): it works every past moment out afresh from the water's clock, so nothing
## is kept between frames and a paused clock holds everything still.
##
## `SouthWaterTile` makes one for each waterline it is asked for (`risen_from()`), hands it the water's cells and
## colors and drives its clock, so the two are one water. Every wall cell's strip (`SeaWallSplash`) reads the
## picture, so all of this is worked out once a frame for a few rows, whatever the length of wall on screen.

const RISEN_SHADER: Shader = preload("res://assets/shaders/sea_wall_water.gdshader")
const EDGE_SHADER: Shader = preload("res://assets/shaders/sea_wall_edge.gdshader")
## World pixels above the waterline that the highest edge reaches, its outline included: a quarter of a
## ground cell, the height the player chose *(2026-12-21: "B would be good")*.
const REACH := Tuning.TILE_SIZE / 4.0
## How far above the waterline a cell's centroid may sit and the cell still be water, in cells: with half a cell,
## a cell that has most of itself in the water counts, and the edge comes down to the waterline here and there.
const RISE := 0.5
## Pixels of the pattern that a pixel of the wall holds at the waterline. A smaller squeeze shows more of a cell's
## breathing, and leaves less room under `REACH` for the tallest cells.
const SQUEEZE := 1.8
## The swell's two waves *(2026-12-21: "wave D is my pick")*: how many crests of each the picture holds, the seconds
## between two crests at one place, the first wave's share, and the height left in a trough.
const SWELL_CRESTS := Vector2(2.0, 3.0)
const SWELL_PERIOD := Vector2(4.5, 7.3)
const SWELL_SHARE := 0.8
const SWELL_LOW := 0.25
## The foam on a rising peak *(2026-12-21: "can we do the E effect but just base it on the position of the
## peaks?")*: how many world pixels it adds to the edge's outline on the highest and fastest, and the seconds a climb
## counts for, which is how long the foam takes to thin.
const FOAM_THICKNESS := 3.0
const FOAM_SECONDS := 1.4
## How long the stone stays wet where the water stood, in seconds, and how dark wet stone is.
const WET_SECONDS := 2.2
const WET_DARKNESS := 0.4
## The moments of the edge that are looked back on, the present one first, and the seconds from one to the next.
const MOMENTS := 8
const STEP_BACK := WET_SECONDS / (MOMENTS - 1)
## World pixels along the wall that one texel of that record stands for.
const COLUMN := 2
## Rows past either end of the drawn ones, which the filter blends the first and the last drawn row with.
const MARGIN := 1

## The edge now and at earlier moments, which the picture's foam and wet stone are read from.
var _edge := SubViewport.new()

## Draws the picture for a waterline at `foot`, a world height, with `risen`, and the record of its edge with `edge`:
## materials that already hold the water's cells (`SouthWaterTile`).
func _init(foot: float, risen: ShaderMaterial, edge: ShaderMaterial) -> void:
	name = "SeaWallWater"
	size = Vector2i(SouthWaterTile.side(), ceili(REACH) + 2 * MARGIN)
	_edge.name = "Edge"
	_edge.size = Vector2i(SouthWaterTile.side() / COLUMN, MOMENTS)
	add_child(_edge)
	_draw_into(_edge, EDGE_SHADER, edge)
	_draw_into(self, RISEN_SHADER, risen)
	for drawing: ShaderMaterial in [risen, edge]:
		drawing.set_shader_parameter("foot", fposmod(foot, SouthWaterTile.side()))
		drawing.set_shader_parameter("rise", RISE * SouthWaterTile.CELL_SIZE)
		drawing.set_shader_parameter("squeeze", SQUEEZE)
		drawing.set_shader_parameter("ceiling", REACH - SouthWaterTile.LINE_WIDTH * 0.5)
		drawing.set_shader_parameter("swell_length", Vector2.ONE * SouthWaterTile.side() / SWELL_CRESTS)
		drawing.set_shader_parameter("swell_period", SWELL_PERIOD)
		drawing.set_shader_parameter("swell_share", SWELL_SHARE)
		drawing.set_shader_parameter("swell_low", SWELL_LOW)
		drawing.set_shader_parameter("column", float(COLUMN))
		drawing.set_shader_parameter("step_back", STEP_BACK)
	risen.set_shader_parameter("foot_row", foot_row())
	risen.set_shader_parameter("edge_record", _edge.get_texture())
	risen.set_shader_parameter("moments", MOMENTS)
	risen.set_shader_parameter("foam_thickness", FOAM_THICKNESS)
	risen.set_shader_parameter("foam_seconds", FOAM_SECONDS)
	risen.set_shader_parameter("wet_seconds", WET_SECONDS)
	risen.set_shader_parameter("wet_darkness", WET_DARKNESS)

## Fills `picture` with `shader`'s drawing, through `drawing`, whenever it is drawn.
func _draw_into(picture: SubViewport, shader: Shader, drawing: ShaderMaterial) -> void:
	drawing.shader = shader
	picture.gui_disable_input = true
	picture.transparent_bg = true
	picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var canvas := ColorRect.new()
	canvas.name = "Drawing"
	canvas.size = Vector2(picture.size)
	canvas.material = drawing
	picture.add_child(canvas)

## Draws the water and its edge again on every frame while `on`, and not at all while not.
func keep_drawing(on: bool) -> void:
	var mode := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	render_target_update_mode = mode
	_edge.render_target_update_mode = mode

## The row of the picture the waterline lies at, in its pixels from the top.
static func foot_row() -> float:
	return ceilf(REACH) + MARGIN
