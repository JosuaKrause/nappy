class_name HarborWater
extends Node
## The harbor's water south of the sea wall and its splash up the wall, worked out by the renderer while the game runs: small pictures,
## each drawn from the ones before it, that every water surface (`SceneryWater`) and every strip of the wall (`SeaWallSplash`) lays in the
## place it has in the world. They are `AROUND` px of wall wide and come round there without a seam. Nothing repeats in time.
##
## - **wall**: how high the water stands at the wall and how fast it rises there, now and at moments back, from the waves alone.
## - **field**: the water's surface, a texel for 2 by 2 px.
## - **foam**: what the splash leaves on the water, from the wall's.
## - **picture**: the water in its few colors, and the splash.
## - **mark** and **stone**: when water was last drawn on each px of the wall, and how wet it still is. The mark alone is remembered.
##
## **It is drawn only while the player's view reaches it** (`look()`), only as wide and as deep as that view, and a part of it a frame
## (`PARTS`), so the water moves 20 times a second at 60 frames a second and slower where the frames are. Every picture has eight bits a channel,
## which every browser that runs the game can draw into. A clock that stands holds it still.

## The world px a picture is wide, how far south of the wall's foot it reaches, which is further than her view does, and how far up the wall.
const AROUND := 1280
const DEEP := 200
const UP := 28
## Rows of the field past what the picture shows: a wave shows what lies up to this many px further out.
const FIELD_PAST := 32
## The moments back the wall's picture holds, and the seconds from one to the next.
const BACKS := 42
const BACK_STEP := 0.1
## The seconds from one moment of the water to the next, and how much sooner one may start, so that three frames of a sixtieth make one.
const PACE := 0.05
const PACE_SLACK := 0.005
## How far outside the view the water is drawn: what the view moves between two moments and between two updates of the residency.
const MARGIN := 48.0
## The clock is handed on taken round here, a whole number of times round the noise and the bursts, before a shader's number loses its hundredths.
const NOW_ROUND := 1280.0
## What is drawn together, in the order one needs the other.
const PARTS: Array[Array] = [["wall", "field", "foam"], ["picture"], ["mark", "stone"]]
const NOISE: Texture2D = preload("res://assets/shaders/harbor_noise.png")
const SHADERS: Dictionary[String, Shader] = {
	"wall": preload("res://assets/shaders/harbor_wall.gdshader"),
	"field": preload("res://assets/shaders/harbor_field.gdshader"),
	"foam": preload("res://assets/shaders/harbor_foam.gdshader"),
	"picture": preload("res://assets/shaders/harbor_picture.gdshader"),
	"mark": preload("res://assets/shaders/harbor_mark.gdshader"),
	"stone": preload("res://assets/shaders/harbor_stone.gdshader"),
}
const SIZES: Dictionary[String, Vector2i] = {
	"wall": Vector2i(AROUND / 4, BACKS),
	"field": Vector2i(AROUND / 2, (DEEP + FIELD_PAST) / 2),
	"foam": Vector2i(AROUND / 2, 30),
	"picture": Vector2i(AROUND, UP + DEEP),
	"mark": Vector2i(AROUND, UP),
	"stone": Vector2i(AROUND, UP),
}
## The water's colors, the one place they are stated.
const COLORS: Dictionary[String, Color] = {
	"deep": Color("1b4058"), "base": Color("245672"), "mid": Color("3b7089"),
	"sky": Color("7fa3b0"), "pale": Color("c3d3d5"), "white": Color("f7f7f2"),
}

## The world height the water begins at, the foot of the sea wall.
var _foot: float
var _drawings: Dictionary[String, ShaderMaterial] = {}
var _views: Dictionary[String, SubViewport] = {}
## What lays the pictures: their colors come already times their cover.
var _laying := CanvasItemMaterial.new()
## The stretch of wall and how far past its foot the view reaches, `MARGIN` included; no width while the view does not reach the water.
var _from := 0.0
var _wide := 0.0
var _deep := 0.0
## The stretch the pictures are drawn over now.
var _stretched := Vector3.ZERO
## The stretch the mark was last drawn over: no width where nothing is known of the stone any more.
var _marked_from := 0.0
var _marked_wide := 0.0
## The moment being drawn, and which of the `PARTS` is next. Below 0 the water has not been drawn since the view came to it.
var _moment := 0.0
var _part := -1
## How many pictures the last frame was told to draw.
var _told := 0

func _init(foot: float) -> void:
	name = "HarborWater"
	_foot = foot
	_laying.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	for title: String in SHADERS:
		_add(title)
	for title: String in SHADERS:
		var drawing := _drawings[title]
		for from: String in SHADERS:
			if from != title:
				drawing.set_shader_parameter(from, _views[from].get_texture())
		for color: String in COLORS:
			drawing.set_shader_parameter(color, COLORS[color])
		drawing.set_shader_parameter("around", float(AROUND))
		drawing.set_shader_parameter("back_step", BACK_STEP)
		drawing.set_shader_parameter("noise", NOISE)
	for title: String in ["wall", "field"]:
		_drawings[title].set_shader_parameter("wave", PackedVector4Array(HarborWaves.SHAPES))
	_drawings["wall"].set_shader_parameter("turn", PackedFloat32Array(HarborWaves.TURNS))

## Adds the picture called `title`.
func _add(title: String) -> void:
	var view := SubViewport.new()
	view.name = title.capitalize()
	view.size = SIZES[title]
	view.transparent_bg = true
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# What is not drawn keeps what it has.
	view.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	var drawing := ShaderMaterial.new()
	drawing.shader = SHADERS[title]
	# Two, for a stretch that runs over the picture's end.
	for n in 2:
		var canvas := ColorRect.new()
		canvas.name = "Part%d" % n
		canvas.material = drawing
		view.add_child(canvas)
	add_child(view)
	_views[title] = view
	_drawings[title] = drawing

## A material for each shader the water is drawn with, for the boot's warm pass to draw once (`Main`): they are first needed as she comes
## toward the shore, where compiling them stops the game.
static func warm_materials() -> Array[ShaderMaterial]:
	var warm: Array[ShaderMaterial] = []
	for shader: Shader in SHADERS.values():
		var drawing := ShaderMaterial.new()
		drawing.shader = shader
		warm.append(drawing)
	return warm

# ------------------------------------------------------------------ laying it ---

## The world height the water begins at.
func foot() -> float:
	return _foot

## The water and its splash, and how dark the stone is that they wetted. A canvas that lays them repeats textures and has `laying()`.
func picture() -> Texture2D:
	return _views["picture"].get_texture()

func stone() -> Texture2D:
	return _views["stone"].get_texture()

func laying() -> Material:
	return _laying

## Where in the pictures a piece of the world is, which lies between `UP` over the foot and `DEEP` under it.
func region_for(piece: Rect2) -> Rect2:
	return Rect2(fposmod(piece.position.x, AROUND), piece.position.y - _foot + UP, piece.size.x, piece.size.y)

# ------------------------------------------------------------------ drawing it ---

## Tells the water that the player sees `view` of the world.
func look(view: Rect2) -> void:
	var near := view.grow(MARGIN)
	var reached := view.has_area() and near.end.y > _foot - UP
	_from = near.position.x
	_wide = minf(near.size.x, AROUND) if reached else 0.0
	_deep = clampf(near.end.y - _foot, 0.0, DEEP)

## Whether the view reaches the water, so that it is drawn.
func _is_seen() -> bool:
	return _wide > 0.0

## Moves the water to `seconds`, once a frame: the next of its parts is drawn, and all of them where the view has just come to it, so that
## it is never laid before it has been drawn.
func set_clock(seconds: float) -> void:
	_told = 0
	if not _is_seen():
		_part = -1
	elif _part < 0:
		_marked_wide = 0.0
		_begin(seconds)
		for part in PARTS.size():
			_draw_part(part)
		_part = 0
	elif _part > 0 or seconds - _moment >= PACE - PACE_SLACK:
		if _part == 0:
			_begin(seconds)
		_draw_part(_part)
		_part = (_part + 1) % PARTS.size()

## How many pictures the last `set_clock()` had drawn.
func pictures_drawn() -> int:
	return _told

## Starts the moment `seconds`: every part of it shows the same water over the same stretch.
func _begin(seconds: float) -> void:
	_moment = seconds
	var phases := PackedFloat32Array()
	for n in HarborWaves.PHASES.size():
		phases.append(fposmod(HarborWaves.PHASES[n] + HarborWaves.TURNS[n] * seconds, TAU))
	for title: String in ["wall", "field"]:
		_drawings[title].set_shader_parameter("phase", phases)
	for title: String in ["foam", "picture"]:
		_drawings[title].set_shader_parameter("now", fposmod(seconds, NOW_ROUND))
	for title: String in ["mark", "stone"]:
		_drawings[title].set_shader_parameter("elapsed", seconds)
	var stretch := Vector3(_from, _wide, _deep)
	if stretch != _stretched:
		_stretched = stretch
		for title: String in _views:
			_stretch(title)
	_drawings["mark"].set_shader_parameter("known_from", _marked_from)
	_drawings["mark"].set_shader_parameter("known_wide", _marked_wide)
	_marked_from = fposmod(_from, AROUND)
	_marked_wide = _wide

## Lets the picture called `title` be drawn over the stretch the view shows alone.
func _stretch(title: String) -> void:
	var view := _views[title]
	var share := float(view.size.x) / AROUND
	var high := float(view.size.y)
	if title == "field":
		high = minf(ceilf((_deep + FIELD_PAST) * 0.5), high)
	elif title == "picture":
		high = minf(ceilf(_deep) + UP, high)
	for n in 2:
		var part := view.get_child(n) as ColorRect
		part.position.x = floorf((fposmod(_from, AROUND) - n * AROUND) * share)
		part.size = Vector2(ceilf(_wide * share) + 1.0, high)
		part.visible = part.position.x + part.size.x > 0.0

func _draw_part(part: int) -> void:
	for title: String in PARTS[part]:
		_views[title].render_target_update_mode = SubViewport.UPDATE_ONCE
		_told += 1
