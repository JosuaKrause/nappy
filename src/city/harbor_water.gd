class_name HarborWater
extends Node
## The harbor's water south of the sea wall and its splash up the wall, worked out by the renderer while the game runs: small pictures,
## each drawn from the ones before it, that every water surface (`SceneryWater`) and every strip of the wall (`SeaWallSplash`) lays in the
## place it has in the world. They are `AROUND` px of wall wide and come round there without a seam. Nothing repeats in time.
##
## - **waves**: the water's surface, a texel for 2 by 2 px (`field`), and under it how high the water stands at the wall and how fast it
##   rises there, now and at moments back (`wall`), from the waves alone.
## - **foam**: what the splash leaves on the water, from the wall's.
## - **picture**: the water in its few colors and the splash, and under it how wet the wall's stone still is (`stone`).
## - **mark**: when water was last drawn on each px of the wall. It alone is remembered.
##
## **It is drawn only while the player's view reaches it, and is never missing where she sees it** (`show_to()`, told the view of every
## frame). A moment of the water is drawn half on one frame and half on the next (`PARTS`), over a stretch a little wider than the view and
## further on the way the view moves; where the view still leaves what is drawn, a whole moment is drawn on that frame. So the water moves
## 20 times a second at 60 frames a second, 15 at 30, and on every second frame where frames are longer. Every picture has eight bits a
## channel, which every browser that runs the game can draw into. A clock that stands holds it still.

## The world px a picture is wide, how far south of the wall's foot it reaches, which is further than her view does, and how far up the wall.
const AROUND := 1280
const DEEP := 200
const UP := 28
## Rows of the field past what the picture shows: a wave shows what lies up to this many px further out.
const FIELD_PAST := 32
## The moments back the wall's rows hold, and the seconds from one to the next.
const BACKS := 42
const BACK_STEP := 0.1
## The rows nothing is drawn in between two things in one picture, so that the filter mixes neither into the other.
const APART := 2
## Where the wall's rows begin in the waves' picture, and the stone's in the water's.
const WALL_ROW := (DEEP + FIELD_PAST) / 2 + APART
const STONE_ROW := UP + DEEP + APART
## The seconds from one moment of the water to the next, and how much sooner one may start, so that three frames of a sixtieth make one.
const PACE := 0.05
const PACE_SLACK := 0.005
## How far outside the view the water is drawn when the view stands still: what it may be off by when it starts, stops or turns.
const MARGIN := 12.0
## The clock is handed on taken round here, a whole number of times round the noise and the bursts, before a shader's number loses its hundredths.
const NOW_ROUND := 1280.0
const NOISE: Texture2D = preload("res://assets/shaders/harbor_noise.png")
## The pictures, in the order one needs the other.
const SIZES: Dictionary[String, Vector2i] = {
	"waves": Vector2i(AROUND / 2, WALL_ROW + BACKS),
	"foam": Vector2i(AROUND / 2, 30),
	"picture": Vector2i(AROUND, STONE_ROW + UP + APART),
	"mark": Vector2i(AROUND, UP),
}
## Which of them are drawn on the first frame of a moment, and which on the second.
const PARTS: Array[Array] = [["waves", "foam"], ["picture", "mark"]]
const SHADERS: Dictionary[String, Shader] = {
	"field": preload("res://assets/shaders/harbor_field.gdshader"),
	"wall": preload("res://assets/shaders/harbor_wall.gdshader"),
	"foam": preload("res://assets/shaders/harbor_foam.gdshader"),
	"picture": preload("res://assets/shaders/harbor_picture.gdshader"),
	"stone": preload("res://assets/shaders/harbor_stone.gdshader"),
	"mark": preload("res://assets/shaders/harbor_mark.gdshader"),
}
## The picture each shader draws in.
const DRAWN_IN: Dictionary[String, String] = {
	"field": "waves", "wall": "waves", "foam": "foam", "picture": "picture", "stone": "picture", "mark": "mark",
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
## The two rectangles each shader is drawn on, the second for a stretch that runs over the picture's end.
var _canvases: Dictionary[String, Array] = {}
var _laying := _laid_over()
## The moment being drawn, the stretch of the world it is drawn over, from the wall's foot down, and which of the `PARTS` is next.
var _moment := 0.0
var _stretch := Rect2()
var _part := 0
## The stretch the picture that is laid now was drawn over: nothing before the first, and once the view has left the water.
var _shown := Rect2()
## Where the view stood as the moment being drawn began, and the clock on the frame before.
var _viewed_from := Vector2.ZERO
var _clock := 0.0
## How many pictures were told to be drawn on the frame `_told_on`.
var _told := 0
var _told_on := -1

func _init(foot: float) -> void:
	name = "HarborWater"
	_foot = foot
	for title: String in SIZES:
		_views[title] = _picture_of(title)
		add_child(_views[title])
	for title: String in SHADERS:
		var drawing := ShaderMaterial.new()
		drawing.shader = SHADERS[title]
		_drawings[title] = drawing
		_canvases[title] = _canvases_for(title)
		for from: String in SIZES:
			if from != DRAWN_IN[title]:
				drawing.set_shader_parameter(from, _views[from].get_texture())
		for color: String in COLORS:
			drawing.set_shader_parameter(color, COLORS[color])
		drawing.set_shader_parameter("around", float(AROUND))
		drawing.set_shader_parameter("back_step", BACK_STEP)
		drawing.set_shader_parameter("wall_row", float(WALL_ROW))
		drawing.set_shader_parameter("stone_row", float(STONE_ROW))
		drawing.set_shader_parameter("noise", NOISE)
	for title: String in ["wall", "field"]:
		_drawings[title].set_shader_parameter("wave", PackedVector4Array(HarborWaves.SHAPES))
	_drawings["wall"].set_shader_parameter("turn", PackedFloat32Array(HarborWaves.TURNS))

static func _picture_of(title: String) -> SubViewport:
	var view := SubViewport.new()
	view.name = title.capitalize()
	view.size = SIZES[title]
	view.transparent_bg = true
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# What is not drawn keeps what it has.
	view.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	return view

func _canvases_for(title: String) -> Array[ColorRect]:
	var canvases: Array[ColorRect] = []
	for n in 2:
		var canvas := ColorRect.new()
		canvas.name = "%s%d" % [title.capitalize(), n]
		canvas.material = _drawings[title]
		_views[DRAWN_IN[title]].add_child(canvas)
		canvases.append(canvas)
	return canvases

## What lays the pictures: their colors come already times their cover.
static func _laid_over() -> CanvasItemMaterial:
	var laying := CanvasItemMaterial.new()
	laying.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return laying

## A material for each shader the water is drawn with, and the one it is laid with, for the boot's warm pass to draw once (`Main`): they are
## first needed as she comes toward the shore, where compiling them stops the game.
static func warm_materials() -> Array[Material]:
	var warm: Array[Material] = [_laid_over()]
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

func laying() -> Material:
	return _laying

## Where in the picture the water of a piece of the world is, which lies between `UP` over the foot and `DEEP` under it.
func region_for(piece: Rect2) -> Rect2:
	return Rect2(fposmod(piece.position.x, AROUND), piece.position.y - _foot + UP, piece.size.x, piece.size.y)

## Where in the picture the wet stone of a piece of the wall is, which lies up to `UP` over the foot.
func stone_region_for(piece: Rect2) -> Rect2:
	var region := region_for(piece)
	region.position.y += STONE_ROW
	return region

# ------------------------------------------------------------------ drawing it ---

## Has the water drawn that the player sees in this frame's `view` of the world at `seconds` of its clock: once a frame, when the camera
## has come to its place.
func show_to(view: Rect2, seconds: float) -> void:
	_told = 0
	_told_on = Engine.get_process_frames()
	if not view.has_area() or view.end.y + MARGIN <= _foot - UP:
		_shown = Rect2()
		_part = 0
	elif not _covers(_stretch if _part > 0 else _shown, view):
		_begin(view, seconds)
		for part in PARTS.size():
			_draw_part(part)
	elif _part > 0:
		_draw_part(_part)
	elif seconds - _moment >= PACE - PACE_SLACK:
		_begin(view, seconds)
		_draw_part(0)
	_clock = seconds

## How many pictures this frame draws.
func pictures_drawn() -> int:
	return _told if _told_on == Engine.get_process_frames() else 0

## Whether everything of the water that `view` shows lies in `stretch`.
func _covers(stretch: Rect2, view: Rect2) -> bool:
	return stretch.has_area() and (stretch.size.x >= AROUND or (stretch.position.x <= view.position.x and stretch.end.x >= view.end.x)) \
			and (stretch.size.y >= DEEP or stretch.end.y >= view.end.y)

## The water the view shows until the next moment is laid: `view` at `seconds`, and where it gets to by then if it goes on as it moved since
## the last moment began. The next one begins once its time has come and the parts of this one are drawn, a frame each.
func _stretch_for(view: Rect2, seconds: float) -> Rect2:
	var on := Vector2.ZERO
	if seconds > _moment:
		var frame := seconds - _clock
		on = (view.position - _viewed_from) * maxf(PARTS.size() * frame, PACE + frame) / (seconds - _moment)
	var near := view.merge(Rect2(view.position + on, view.size)).grow(MARGIN)
	return Rect2(near.position.x, _foot, minf(near.size.x, AROUND), clampf(near.end.y - _foot, 1.0, DEEP))

## Starts the moment `seconds`: every part of it shows the same water over the same stretch.
func _begin(view: Rect2, seconds: float) -> void:
	var stretch := _stretch_for(view, seconds)
	_moment = seconds
	_viewed_from = view.position
	_part = 0
	if stretch != _stretch:
		_stretch = stretch
		_stretch_out("field", 0.0, ceilf((stretch.size.y + FIELD_PAST) * 0.5))
		_stretch_out("wall", WALL_ROW, BACKS)
		_stretch_out("foam", 0.0, SIZES["foam"].y)
		_stretch_out("picture", 0.0, UP + ceilf(stretch.size.y))
		_stretch_out("stone", STONE_ROW, UP)
		_stretch_out("mark", 0.0, UP)
	var phases := PackedFloat32Array()
	for n in HarborWaves.PHASES.size():
		phases.append(fposmod(HarborWaves.PHASES[n] + HarborWaves.TURNS[n] * seconds, TAU))
	for title: String in ["wall", "field"]:
		_drawings[title].set_shader_parameter("phase", phases)
	for title: String in ["foam", "picture"]:
		_drawings[title].set_shader_parameter("now", fposmod(seconds, NOW_ROUND))
	for title: String in ["mark", "stone"]:
		_drawings[title].set_shader_parameter("elapsed", seconds)
		# The columns the mark was told of a moment ago: of any other nothing is known any more.
		_drawings[title].set_shader_parameter("known_from", fposmod(_shown.position.x, AROUND))
		_drawings[title].set_shader_parameter("known_wide", _shown.size.x)

## Lets the shader called `title` draw `high` rows of its picture from `row` down, over the stretch alone.
func _stretch_out(title: String, row: float, high: float) -> void:
	var share := float(SIZES[DRAWN_IN[title]].x) / AROUND
	for n in 2:
		var canvas: ColorRect = _canvases[title][n]
		canvas.position = Vector2(floorf((fposmod(_stretch.position.x, AROUND) - n * AROUND) * share), row)
		canvas.size = Vector2(ceilf(_stretch.size.x * share) + 1.0, high)
		canvas.visible = canvas.position.x + canvas.size.x > 0.0

func _draw_part(part: int) -> void:
	for title: String in PARTS[part]:
		_views[title].render_target_update_mode = SubViewport.UPDATE_ONCE
		_told += 1
	_part = (part + 1) % PARTS.size()
	if _part == 0:
		_shown = _stretch
