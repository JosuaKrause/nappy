extends "res://game/recordings/screens/ask.gd"
## Takes pictures of the old game's screens, to be looked at beside those `tools/painter-page/draw.mjs --screens`
## takes of the new game's: the same states, in the same windows. `pictures.sh` beside it runs this.
##
## The words after `--`: `--no-save` and the folder the pictures go to. It needs a display, unlike `ask.gd`.

## The windows: the file's prefix, the window's px, whether a thumb walks in it. The first two are a phone held
## both ways at its 2.25 px to a point.
const WINDOWS: Array = [
	["448x811", Vector2i(1008, 1825), true],
	["811x448", Vector2i(1825, 1008), true],
	["1280x720", Vector2i(1280, 720), false],
]
const STREET := Color(0.44, 0.45, 0.44)
const COSTS_HER := Color(0.812, 0.259, 0.208)
## The world's middle the pictures are taken at: at twice the size, 640 by 360 px of world fill the box.
const SEEN_MIDDLE := Vector2(320.0, 180.0)


## A plain node that draws what it is handed.
class Drawing extends Node2D:
	var does: Callable

	## Overrides CanvasItem._draw.
	func _draw() -> void:
		does.call(self)


var _folder := ""
var _window_name := ""
var _window_px := Vector2i.ZERO
var _upright := false
var _has_touch := false


## Overrides Node._ready.
func _ready() -> void:
	_take.call_deferred()


func _take() -> void:
	var words := OS.get_cmdline_user_args()
	_folder = words[words.size() - 1]
	Engine.time_scale = 0.0
	Input.emulate_mouse_from_touch = false
	_atlas = AtlasLibrary.new()
	for group in AtlasTable.baked().groups():
		_atlas.acquire(group)
	for window: Array in WINDOWS:
		_window_name = window[0]
		_window_px = window[1]
		_has_touch = window[2]
		_upright = ScreenOrientation.wants_rotation(Vector2(_window_px), _has_touch)
		await _present()
		await _the_title()
		await _the_meters()
		await _the_fade()
		await _the_pause()
		await _the_summaries()
		await _the_sizes()
	for group in AtlasTable.baked().groups():
		_atlas.release(group)
	get_tree().quit()


## The window as a player's: its px, and the box the game is laid out in, turned on an upright phone.
func _present() -> void:
	var root := get_tree().root
	root.size = _window_px
	root.content_scale_size = ScreenOrientation.content_scale_size(_upright)
	var seen := Transform2D(0.0, Vector2(ZOOM, ZOOM), 0.0, ScreenOrientation.DESIGN_SIZE * 0.5 - SEEN_MIDDLE * ZOOM)
	if _upright:
		seen = Transform2D(PI * 0.5, Vector2(ScreenOrientation.ROTATED_SIZE.x, 0.0)) * seen
	root.canvas_transform = seen
	await _frames(3)


## The gray street behind every screen.
func _street() -> Drawing:
	var street := Drawing.new()
	street.does = func(on: Node2D) -> void: on.draw_rect(Rect2(0.0, 0.0, 640.0, 360.0), STREET)
	street.z_index = -10
	add_child(street)
	return street


func _turn(layer: CanvasLayer) -> void:
	ScreenOrientation.apply_to_layer(layer, _upright)


## The picture as the window shows it: what the engine drew, in the middle of black where the box's shape is not the
## window's.
func _keep(name_of: String) -> void:
	await _frames(6)
	await RenderingServer.frame_post_draw
	var drawn := get_tree().root.get_texture().get_image()
	drawn.convert(Image.FORMAT_RGBA8)
	var window := Image.create_empty(_window_px.x, _window_px.y, false, Image.FORMAT_RGBA8)
	window.fill(Color.BLACK)
	window.blit_rect(drawn, Rect2i(Vector2i.ZERO, drawn.get_size()), (_window_px - drawn.get_size()) / 2)
	window.save_png(_folder.path_join("%s-%s.png" % [_window_name, name_of]))


func _the_title() -> void:
	var street := _street()
	var title := _new_title(_has_touch, _run_of(1, 3, false))
	title.open(false, true, false)
	(title.get_node(^"Root/Version") as Label).visible = false
	_turn(title)
	await _keep("title")
	await _retire(title)
	street.free()


## The HUD on day 9 with her thought, the fire truck's badge at the edge, and a rim.
func _the_meters() -> void:
	var street := _street()
	var thing := _a_thing_that_costs_her()
	var baby := Crib.new()
	add_child(baby)
	baby.add_to_group("baby")
	var hud := _new_hud(_has_touch, false, false, _run_of(9, 3, false))
	hud.call("set_rotated", _upright)
	_turn(hud)
	EventBus.sleepiness_changed.emit(0.0)
	EventBus.excitement_changed.emit(62.0)
	EventBus.day_time_changed.emit(95.0, 210.0)
	hud.call("say_once", Texts.THOUGHT_PARK)
	var edge := DangerEdge.new()
	edge.use_atlas(_atlas)
	edge.use_rotated(_upright)
	var layer := CanvasLayer.new()
	var box := Control.new()
	ScreenOrientation.pin_to_design_box(box)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_child(edge)
	layer.add_child(box)
	_turn(layer)
	add_child(layer)
	edge.set_process(false)
	var row := _rows().by_id("fire_truck")
	var place := Vector2(900.0, 200.0)
	edge.draw.connect(func() -> void:
		edge.call("_draw_arrow", row, place, place.distance_to(SEEN_MIDDLE), get_tree().root.canvas_transform))
	edge.queue_redraw()
	await _keep("meters")
	baby.free()
	thing.free()
	await _retire(layer)
	await _retire(hud)
	street.free()


## The pause's lesson as it leaves, at two steps of its fade, under the clock: what a line's dark edge looks like while
## the line goes.
func _the_fade() -> void:
	for step: Array in [["fade-6", 0.6], ["fade-3", 0.3]]:
		var street := _street()
		var hud := _new_hud(_has_touch, false, false, _run_of(9, 3, false))
		hud.call("set_rotated", _upright)
		_turn(hud)
		EventBus.day_time_changed.emit(95.0, 210.0)
		hud.call("say_once", Texts.PAUSE_LESSON % Texts.PAUSE_TOKEN)
		var lines := hud.get("_lines") as HudLines
		lines.set("_teach_left", step[1] as float)
		await _keep(step[0] as String)
		await _retire(hud)
		street.free()


## The rim of the pause's picture at its fullest, as the new side lays it.
func _a_thing_that_costs_her() -> Node2D:
	var picture := _atlas.region("ui/pause")
	var at := Rect2(Vector2(300.0, 130.0) - Vector2(picture.get_size().x * 0.5, picture.get_size().y),
			picture.get_size())
	var holder := Node2D.new()
	add_child(holder)
	var rim := EntityHalo.new(func(on: CanvasItem) -> void: on.draw_texture_rect(picture, at, false),
			func() -> float: return 0.0)
	holder.add_child(rim)
	rim.pin_full(COSTS_HER)
	rim.set_process(false)
	return holder


func _the_pause() -> void:
	var street := _street()
	var joystick: TouchControls = null
	if not _has_touch:
		joystick = _joystick()
		add_child(joystick)
	var pause := _new_pause(_has_touch, _run_of(1, 3, false))
	pause.open()
	_turn(pause)
	await _keep("pause")
	await _retire(pause)
	if joystick != null:
		joystick.free()
	street.free()


## A lost day, a won one, and a won one with the longest brief of the game as its opening and its brief.
func _the_summaries() -> void:
	var longest := ""
	for brief: String in Texts.DAY_BRIEF.values():
		if brief.to_utf8_buffer().size() >= longest.to_utf8_buffer().size():
			longest = brief
	var won := {"heading": "Day 1", "title": "She slept all the way home.", "sentence": true,
			"note": "Nerves left: **", "prose": "", "body": "Time left: 1:35", "brief": Texts.DAY_BRIEF[2],
			"go_on": true, "loss": false}
	var lost := won.duplicate()
	lost.merge({"heading": "Day lost", "title": "She started crying after 0:10. There is no settling now.",
			"loss": true}, true)
	var long_text := won.duplicate()
	long_text.merge({"prose": longest, "body": "\nTime left: 1:35", "brief": longest}, true)
	var named: Array = [["loss", lost], ["won", won], ["long-text", long_text]]
	for one: Array in named:
		var street := _street()
		var summary := _new_summary(_has_touch)
		summary.call("show_summary", _model(one[1] as Dictionary), 1)
		_turn(summary)
		await _keep(one[0] as String)
		await _retire(summary)
		street.free()


## A line at every size a screen writes in, with and without its outline, as `screens.rs` sets them.
func _the_sizes() -> void:
	var street := _street()
	var layer := CanvasLayer.new()
	var written := Drawing.new()
	written.does = func(on: Node2D) -> void:
		var font := ThemeDB.fallback_font
		var down := 0.0
		# The second number is the outline as it is drawn; the engine's outline size is four times that.
		var lines: Array = [[12, 0.0], [12, 1.25], [13, 0.0], [15, 0.0], [18, 0.0], [22, 1.25], [26, 2.0], [38, 3.0],
				[64, 2.0], [88, 2.5]]
		for line: Array in lines:
			var size: int = line[0]
			var outline: float = line[1]
			down += size * 1.3 + 6.0
			var words := "Walk until she sleeps, then bring her home. 0:47 · 100%"
			if outline > 0.0:
				on.draw_string_outline(font, Vector2(20.0, down), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size,
						roundi(outline * 4.0), Color.BLACK)
			on.draw_string(font, Vector2(20.0, down), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size,
					Color(0.96, 0.93, 0.85))
	layer.add_child(written)
	_turn(layer)
	add_child(layer)
	await _keep("sizes")
	await _retire(layer)
	street.free()
