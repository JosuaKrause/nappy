extends Node
## The harbor's water worked out live: small pictures that the renderer draws one from the other, and nothing prerendered. `picture()` holds the
## water and what of it stands on the wall, `stone()` how dark the stone is that it wetted; both are `around` px of wall wide and repeat.
##
## - **wall**: how high the water stands at the wall and how fast it rises there, now and at moments back, from the waves alone.
## - **field**: the water's surface, a texel for 2 by 2 px.
## - **foam**: what the splash leaves on the water, from the wall's.
## - **picture**: the water in its few colors, and the splash.
## - **mark** and **stone**: when water was last drawn on each px of the wall, and how wet it still is.

const DEEP := 136
const UP := 28
const BACK_STEP := 0.1
const BACKS := 42
const COLORS := {"deep": "1b4058", "base": "245672", "mid": "3b7089", "sky": "7fa3b0", "pale": "c3d3d5", "white": "f7f7f2"}

var _here: String
var _around: int
var _waves: Array = []
var _drawings: Dictionary[String, ShaderMaterial] = {}
var _views: Dictionary[String, SubViewport] = {}
var _phases := PackedFloat32Array()

func _init(here: String) -> void:
	name = "LiveWater"
	_here = here
	var made: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(here + "/waves.json"))
	_around = int(made["around"])
	_waves = made["waves"]
	var noise := ImageTexture.create_from_image(Image.load_from_file(here + "/noise.png"))
	# Drawn in this order where several are drawn in one frame, so each reads what the one before it has just drawn.
	_add("wall", Vector2i(_around >> 2, BACKS))
	_add("field", Vector2i(_around >> 1, (DEEP >> 1) + 8))
	_add("foam", Vector2i(_around >> 1, 30))
	_add("picture", Vector2i(_around, UP + DEEP))
	_add("mark", Vector2i(_around, UP))
	_add("stone", Vector2i(_around, UP))
	for kept: SubViewport in _views.values():
		kept.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	look_at(0.0, _around)
	for drawing: ShaderMaterial in _drawings.values():
		drawing.set_shader_parameter("around", float(_around))
		drawing.set_shader_parameter("back_step", BACK_STEP)
		drawing.set_shader_parameter("noise", noise)
		for from: String in _views:
			drawing.set_shader_parameter(from, _views[from].get_texture())
		for color: String in COLORS:
			drawing.set_shader_parameter(color, Color(str(COLORS[color])))
		drawing.set_shader_parameter("wave", PackedVector4Array(_waves.map(
				func(w: Dictionary) -> Vector4: return Vector4(w["along"], w["out"], w["both"], w["high"]))))
		drawing.set_shader_parameter("turn", PackedFloat32Array(_waves.map(func(w: Dictionary) -> float: return w["turn"])))

func _add(title: String, pixels: Vector2i) -> void:
	var view := SubViewport.new()
	view.name = title
	view.size = pixels
	view.transparent_bg = true
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var drawing := ShaderMaterial.new()
	drawing.shader = load("%s/%s.gdshader" % [_here, title])
	# Two, for a stretch that runs over the picture's end; what neither covers is not drawn and keeps what it has.
	for n in 2:
		var canvas := ColorRect.new()
		canvas.name = "Part%d" % n
		canvas.size = Vector2(pixels)
		canvas.material = drawing
		view.add_child(canvas)
	add_child(view)
	_views[title] = view
	_drawings[title] = drawing

## Draws only the water over the `wide` px of wall from the world's `from` on, which is what the screen shows and a little more.
func look_at(from: float, wide: float) -> void:
	for view: SubViewport in _views.values():
		var share := float(view.size.x) / _around
		for n in 2:
			var part: ColorRect = view.get_node("Part%d" % n)
			part.position.x = floorf((fposmod(from, _around) - n * _around) * share)
			part.size.x = ceilf(wide * share) + 1.0
			part.visible = n == 0 or part.position.x + part.size.x > 0.0

## What is drawn together, in the order one needs the other.
const PARTS: Array[Array] = [["wall", "field", "foam"], ["picture"], ["mark", "stone"]]

## Draws the water as it is `seconds` into its clock, all of it in one frame.
func draw_at(seconds: float) -> void:
	for part in PARTS.size():
		draw_part(part, seconds)

## Draws one of the `PARTS` of the water as it is `seconds` into its clock. A caller that draws a part a frame, all three of them for one
## moment, has the water move 20 times a second and no frame that carries all of it.
func draw_part(part: int, seconds: float) -> void:
	if part == 0:
		_phases = PackedFloat32Array(_waves.map(
				func(w: Dictionary) -> float: return fposmod(float(w["phase"]) + float(w["turn"]) * seconds, TAU)))
	for title: String in PARTS[part]:
		var drawing := _drawings[title]
		if part == 0:
			drawing.set_shader_parameter("phase", _phases)
		drawing.set_shader_parameter("now", fposmod(seconds, 1280.0))
		drawing.set_shader_parameter("elapsed", seconds)
		drawing.set_shader_parameter("drawn_at", seconds)
		_views[title].render_target_update_mode = SubViewport.UPDATE_ONCE

func view(title: String) -> SubViewport:
	return _views[title]

func views() -> Array[SubViewport]:
	var all: Array[SubViewport] = []
	all.assign(_views.values())
	return all

func around() -> int:
	return _around
