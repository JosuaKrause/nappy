class_name SeaWallWater
extends SubViewport
## The south water risen up the foot of the sea wall, as one live picture a repeat of the water's tile wide
## *(2026-12-21: "the shapes should come from the voronoi")*. Its edge is the outline of the tile's own cells that
## reach over the waterline, squeezed into the wall's foot and lifted and lowered by a slow swell; which cells
## those are follows from where the waterline crosses the pattern, so it holds for a wall at any place. Under the
## edge the wall shows the water's own drawing, which slides in toward it (`SouthWaterTile.INFLOW`). Where an outline
## that lies along the edge comes up to it, white splashes over it *(2026-12-21: "what would look good is if the
## splash happens when a horizontal line would reach the wall")*, and the stone the water has stood on stays dark for
## a moment.
##
## The picture holds how much of each there is, and every wall cell's strip (`SeaWallSplash`) turns that into colors,
## so all of this is worked out once a frame for a few rows, whatever the length of wall on screen. When
## an outline came and where the water stood are read off a second picture, the record of the edge at the last
## ticks of the water's clock (`assets/shaders/sea_wall_edge.gdshader`), and a third holds the edge now and
## how far its splash has come (`assets/shaders/sea_wall_now.gdshader`). Each is worked out from the clock alone, so a
## paused clock holds everything still and nothing depends on the frames before.
##
## `SouthWaterTile` makes one for each waterline it is asked for (`risen_from()`), hands it the water's cells and drives
## its clock, so the two are one water.

const RISEN_SHADER: Shader = preload("res://assets/shaders/sea_wall_water.gdshader")
const EDGE_SHADER: Shader = preload("res://assets/shaders/sea_wall_edge.gdshader")
const NOW_SHADER: Shader = preload("res://assets/shaders/sea_wall_now.gdshader")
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
## The white splash over the edge *(2026-12-21: "it should go highest at the highest points and then become smaller as
## the points are lower")*: the most world pixels it would stand over an edge at `REACH`, the height of the edge, in
## world pixels above the waterline, from which down there is none, and the seconds from its first white to its
## last. The record of the edge has to reach back over a splash's whole life (`MOMENTS`), and a place gets the
## next one after `SouthWaterTile.CELL_SIZE / INFLOW` seconds or so, which are what a slower one runs into.
const SPLASH_MOST := 9.0
const SPLASH_FROM := 1.5
const SPLASH_SECONDS := 1.6
## How long the stone stays wet where the water stood at its top *(2026-12-21: "wet stone is like an
## afterimage")*, in seconds after that top, how many of them pass before it starts to dry, while the water sinks
## away from it, and how dark it is till then. The splash leaves none: it is spray, off the stone.
const WET_SECONDS := 2.5
const WET_HOLD := 0.8
const WET_DARKNESS := 0.55
## The ticks of the clock that the record of the edge looks back on, and the seconds from one to the next.
const MOMENTS := 15
const STEP_BACK := 0.2
## World pixels along the wall that one texel of that record stands for.
const COLUMN := 2
## Rows past either end of the drawn ones, which the filter blends the first and the last drawn row with.
const MARGIN := 1

## The edge at the last ticks, and the edge and its splash now.
var _edge := SubViewport.new()
var _now := SubViewport.new()
## What the three of them are drawn with.
var _drawings: Array[ShaderMaterial] = []
## The last tick of the clock, `STEP_BACK` seconds each, that the drawings were told; none before the first.
var _tick := -1

## Draws the picture for a waterline at `foot`, a world height, with `risen`, the record of its edge with
## `edge` and the present moment with `now`: materials that already hold the water's cells (`SouthWaterTile`).
func _init(foot: float, risen: ShaderMaterial, edge: ShaderMaterial, now: ShaderMaterial) -> void:
	name = "SeaWallWater"
	size = Vector2i(SouthWaterTile.side(), ceili(REACH + SPLASH_MOST) + 2 * MARGIN)
	_edge.name = "Edge"
	_edge.size = Vector2i(SouthWaterTile.side() / COLUMN, MOMENTS)
	add_child(_edge)
	_draw_into(_edge, EDGE_SHADER, edge)
	_now.name = "Now"
	_now.size = Vector2i(_edge.size.x, 1)
	add_child(_now)
	_draw_into(_now, NOW_SHADER, now)
	_draw_into(self, RISEN_SHADER, risen)
	_drawings.assign([risen, edge, now])
	for drawing in _drawings:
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
		drawing.set_shader_parameter("moments", MOMENTS)
	risen.set_shader_parameter("foot_row", foot_row())
	risen.set_shader_parameter("edge_record", _edge.get_texture())
	now.set_shader_parameter("edge_record", _edge.get_texture())
	now.set_shader_parameter("splash_seconds", SPLASH_SECONDS)
	risen.set_shader_parameter("now_record", _now.get_texture())
	risen.set_shader_parameter("splash_most", SPLASH_MOST)
	risen.set_shader_parameter("splash_from", SPLASH_FROM)
	risen.set_shader_parameter("wet_seconds", WET_SECONDS)
	risen.set_shader_parameter("wet_hold", WET_HOLD)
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

## Draws the picture again on every frame while `on`, and the record on every tick, and neither while not. The ground
## says so on every frame, so only a change of it draws the record.
func keep_drawing(on: bool) -> void:
	var mode := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if mode == render_target_update_mode:
		return
	render_target_update_mode = mode
	_now.render_target_update_mode = mode
	_edge.render_target_update_mode = SubViewport.UPDATE_ONCE if on else SubViewport.UPDATE_DISABLED

## Tells it the water's clock says `seconds`, which its drawings are handed by `SouthWaterTile`: when a tick has
## passed, they are told which it is and the record of the edge is drawn again.
func set_clock(seconds: float) -> void:
	var tick := floori(seconds / STEP_BACK + 1e-3)
	if tick == _tick:
		return
	_tick = tick
	for drawing in _drawings:
		drawing.set_shader_parameter("tick", tick)
	if render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		_edge.render_target_update_mode = SubViewport.UPDATE_ONCE

## The row of the picture the waterline lies at, in its pixels from the top.
static func foot_row() -> float:
	return ceilf(REACH + SPLASH_MOST) + MARGIN
