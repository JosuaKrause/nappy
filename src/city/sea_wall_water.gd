class_name SeaWallWater
extends SubViewport
## The south water risen up the foot of the sea wall, as one live picture a repeat of the water's tile wide
## *(2026-12-21: "the shapes should come from the voronoi")*. Its edge is the outline of the tile's own cells that
## reach over the waterline, squeezed into the wall's foot and lifted and lowered by a slow swell; which cells
## those are follows from where the waterline crosses the pattern, so it holds for a wall at any place. Under the
## edge the wall shows the water's own drawing, which pushes in toward it and eases off (`SouthWaterTile.SURGE`). Where a
## level white line of that drawing comes to touch the edge, white splashes over it *(2026-12-22: "the moment a white
## line hits the wall I get the splash")*, tall in the water's push and low in its ease, and the stone stays dark for a while wherever there was water or splash
## *(2026-12-22: "wherever there was any water/splash drawn it is wet and fades back to dry")*.
##
## The picture holds how much of each there is, and every wall cell's strip (`SeaWallSplash`) turns that into colors,
## so all of this is worked out once a frame for a few rows, whatever the length of wall on screen. It draws from
## four small records, each a picture of its own:
## - **Now**: how high the edge stands and how far the splash over it has come (`sea_wall_now.gdshader`).
## - **Clear** and **Touch**: when no line lay at the edge last, and so when the last one came to it, read from the
##   tile's own pixels (`sea_wall_touch.gdshader`).
## - **Mark**: when each pixel of this picture last had water or splash on it, read from this picture
##   (`sea_wall_mark.gdshader`), so what is wet follows from what was drawn.
##
## The last three are never cleared: a pixel that nothing is written to keeps the moment it has. The moments are the water's
## clock's, so a paused clock holds everything still.
##
## `SouthWaterTile` makes one for each waterline it is asked for (`risen_from()`), hands it the water's cells and drives
## its clock, so the two are one water.

const RISEN_SHADER: Shader = preload("res://assets/shaders/sea_wall_water.gdshader")
const NOW_SHADER: Shader = preload("res://assets/shaders/sea_wall_now.gdshader")
const TOUCH_SHADER: Shader = preload("res://assets/shaders/sea_wall_touch.gdshader")
const MARK_SHADER: Shader = preload("res://assets/shaders/sea_wall_mark.gdshader")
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
## the points are lower")*: the most world pixels it would stand over an edge at `REACH`, the most over one that lies at the
## waterline, where a line that touches it still has to be seen to splash, and the seconds from its first white to its last
## where the water slides evenly.
const SPLASH_MOST := 10.5
const SPLASH_LEAST := 2.5
const SPLASH_SECONDS := 1.6
## The splashes come in surges with the water's slide *(inbox #2696: "yes on the water", to water that pushes in and eases
## off with the splashes at the wall in surges)*. A splash started at the fastest of the push stands `SPLASH_MOST` high
## at most; one started where the slide is slowest stands this share of that, though never under `SPLASH_LEAST`.
const SPLASH_EASE_SIZE := 0.35
## How long those two stand, each as a share of `SPLASH_SECONDS`, so the tall ones of a push stand together and the low
## ones of the ease are soon gone.
const SPLASH_EASE_STAY := 0.6
const SPLASH_PUSH_STAY := 1.25
## How long the stone stays wet, in seconds after water or splash was last drawn on it *(2026-12-22: "so it doesn't look like
## just a replay of the splash itself")*, how many of them pass before it starts to dry, and how dark it is till then: subtle, and
## no darker where marks lie over one another. It dries slower the drier it is, so for most of the time a mark is faint.
const WET_SECONDS := 20.0
const WET_HOLD := 0.8
const WET_DARKNESS := 0.35
## World pixels along the wall that one texel of the record of the edge stands for.
const COLUMN := 2
## Rows past either end of the drawn ones, which the filter blends the first and the last drawn row with.
const MARGIN := 1

## The records it draws from.
var _now := SubViewport.new()
var _clear := SubViewport.new()
var _touch := SubViewport.new()
var _mark := SubViewport.new()
## What the mark is drawn with.
var _marking := ShaderMaterial.new()
## The water's clock as it was last told while the picture is drawn, and below nothing while it is not.
var _clock := -1.0

## Draws the picture for a waterline at `foot`, a world height, of the water in `tile`: with `risen`, and its records with
## `now`, `clear` and `touch`, materials that already hold the water's cells and colors (`SouthWaterTile`).
func _init(foot: float, tile: ViewportTexture, risen: ShaderMaterial, now: ShaderMaterial, clear: ShaderMaterial,
		touch: ShaderMaterial) -> void:
	name = "SeaWallWater"
	size = Vector2i(SouthWaterTile.side(), ceili(REACH + SPLASH_MOST) + 2 * MARGIN)
	_draw_into(self, RISEN_SHADER, risen)
	_add_record(_now, "Now", Vector2i(SouthWaterTile.side() / COLUMN, 1), NOW_SHADER, now)
	_add_record(_clear, "Clear", Vector2i(SouthWaterTile.side(), 1), TOUCH_SHADER, clear)
	_add_record(_touch, "Touch", Vector2i(SouthWaterTile.side(), 1), TOUCH_SHADER, touch)
	_add_record(_mark, "Mark", size, MARK_SHADER, _marking)
	# Cleared before their first drawing and never again.
	for kept: SubViewport in [_clear, _touch, _mark]:
		kept.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	for drawing: ShaderMaterial in [risen, now, clear, touch]:
		drawing.set_shader_parameter("foot", fposmod(foot, SouthWaterTile.side()))
		drawing.set_shader_parameter("rise", RISE * SouthWaterTile.CELL_SIZE)
		drawing.set_shader_parameter("squeeze", SQUEEZE)
		drawing.set_shader_parameter("ceiling", REACH - SouthWaterTile.LINE_WIDTH * 0.5)
		drawing.set_shader_parameter("swell_length", Vector2.ONE * SouthWaterTile.side() / SWELL_CRESTS)
		drawing.set_shader_parameter("swell_period", SWELL_PERIOD)
		drawing.set_shader_parameter("swell_share", SWELL_SHARE)
		drawing.set_shader_parameter("swell_low", SWELL_LOW)
		drawing.set_shader_parameter("column", float(COLUMN))
		drawing.set_shader_parameter("splash_most", SPLASH_MOST)
		drawing.set_shader_parameter("splash_least", SPLASH_LEAST)
	now.set_shader_parameter("touch_record", _touch.get_texture())
	now.set_shader_parameter("splash_seconds", SPLASH_SECONDS)
	now.set_shader_parameter("ease_size", SPLASH_EASE_SIZE)
	now.set_shader_parameter("ease_stay", SPLASH_EASE_STAY)
	now.set_shader_parameter("push_stay", SPLASH_PUSH_STAY)
	for reading: ShaderMaterial in [clear, touch]:
		reading.set_shader_parameter("water", tile)
		reading.set_shader_parameter("now_record", _now.get_texture())
		reading.set_shader_parameter("coming", reading == touch)
	touch.set_shader_parameter("clear_record", _clear.get_texture())
	_marking.set_shader_parameter("wall_water", get_texture())
	_marking.set_shader_parameter("drawn_at", 0.0)
	risen.set_shader_parameter("foot_row", foot_row())
	risen.set_shader_parameter("now_record", _now.get_texture())
	risen.set_shader_parameter("wet_record", _mark.get_texture())
	risen.set_shader_parameter("wet_seconds", WET_SECONDS)
	risen.set_shader_parameter("wet_hold", WET_HOLD)
	risen.set_shader_parameter("wet_darkness", WET_DARKNESS)

## Adds `record`, called `title` and of `pixels`, drawn with `shader` through `drawing`.
func _add_record(record: SubViewport, title: String, pixels: Vector2i, shader: Shader, drawing: ShaderMaterial) -> void:
	record.name = title
	record.size = pixels
	add_child(record)
	_draw_into(record, shader, drawing)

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

## Draws the picture and its records again on every frame while `on`, and none of them while not.
func keep_drawing(on: bool) -> void:
	for picture: SubViewport in [self, _now, _clear, _touch, _mark]:
		picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

## Tells it the water's clock says `seconds`, which its drawings are handed by `SouthWaterTile`. The engine draws a
## picture's children before the picture, so the mark is taken from the picture of the frame before, and is told when that was.
## Once the water has stood undrawn that picture is an old one and keeps its old moment, or stone would be wet where water
## was long ago.
func set_clock(seconds: float) -> void:
	var drawn := render_target_update_mode == SubViewport.UPDATE_ALWAYS
	if drawn and _clock >= 0.0:
		_marking.set_shader_parameter("drawn_at", _clock)
	_clock = seconds if drawn else -1.0

## The row of the picture the waterline lies at, in its pixels from the top.
static func foot_row() -> float:
	return ceilf(REACH + SPLASH_MOST) + MARGIN
