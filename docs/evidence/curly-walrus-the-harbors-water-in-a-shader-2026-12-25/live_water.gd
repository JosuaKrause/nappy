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
var _drawings: Array[ShaderMaterial] = []
var _views: Dictionary[String, SubViewport] = {}
var _drawn_at := -1.0

func _init(here: String) -> void:
	name = "LiveWater"
	_here = here
	var made: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(here + "/waves.json"))
	_around = int(made["around"])
	_waves = made["waves"]
	var noise := ImageTexture.create_from_image(Image.load_from_file(here + "/noise.png"))
	_add("wall", Vector2i(_around >> 2, BACKS))
	_add("field", Vector2i(_around >> 1, (DEEP >> 1) + 8))
	_add("foam", Vector2i(_around >> 1, 30))
	_add("mark", Vector2i(_around, UP))
	_add("stone", Vector2i(_around, UP))
	_add("picture", Vector2i(_around, UP + DEEP))
	_views["mark"].render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	for drawing in _drawings:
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
	var canvas := ColorRect.new()
	canvas.size = Vector2(pixels)
	canvas.material = drawing
	view.add_child(canvas)
	add_child(view)
	_views[title] = view
	_drawings.append(drawing)

## Draws the water as it is `seconds` into its clock, once.
func draw_at(seconds: float) -> void:
	var phases := PackedFloat32Array(_waves.map(
			func(w: Dictionary) -> float: return fposmod(float(w["phase"]) + float(w["turn"]) * seconds, TAU)))
	for drawing in _drawings:
		drawing.set_shader_parameter("phase", phases)
		drawing.set_shader_parameter("now", fposmod(seconds, 1280.0))
		drawing.set_shader_parameter("elapsed", seconds)
		drawing.set_shader_parameter("drawn_at", _drawn_at)
	_drawn_at = seconds
	for view: SubViewport in _views.values():
		view.render_target_update_mode = SubViewport.UPDATE_ONCE

func view(title: String) -> SubViewport:
	return _views[title]

func views() -> Array[SubViewport]:
	var all: Array[SubViewport] = []
	all.assign(_views.values())
	return all

func around() -> int:
	return _around
