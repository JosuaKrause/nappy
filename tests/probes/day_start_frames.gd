extends Node
## The start of a day, frame by frame in real time: how long every drawn frame took, where the camera
## looked, whether she and the HUD were shown. What a hitch or a jump at the hand-over from day 1's
## opening shot (`OpeningShot`) to her first step is read from, and a later day's door beat.
##
## It boots the real `scenes/main.tscn` with the title up, answers the title as a key press does, and
## holds the way she faces once the game has given her back. Windowed, from the project root:
##
##   DAY_START_CSV=/tmp/start.csv godot --path . --resolution 1280x720 \
##     res://tests/probes/day_start_frames.tscn -- --no-save
##
## The city is `DAY_START_SEED` (2 when unset), the day `DAY_START_DAY` (1), and the frames kept run from
## `DAY_START_BEFORE` seconds (2) before play begins to `DAY_START_AFTER` seconds (4) after. With
## `DAY_START_PICTURES` a folder, every picture near her door is saved there too, numbered as the rows are: then add `--fixed-fps 60
## --disable-vsync`, and read no time from that run. `DAY_START_STAND` has her stand that many seconds once she is
## hers and then walk down the screen, off her door, in place of walking the way she faces. `DAY_START_RECORD=1`
## keeps the per-system frame record (`FrameRecorder`) too. A time is read against a second run and the
## machine's load (`tools/machine-quiet.py`).

const MainScript := preload("res://src/main.gd")
const LAST := 1000000000

## The callback that runs after every other one of the frame's process step.
class After extends Node:
	var at := 0

	func _process(_delta: float) -> void:
		at = Time.get_ticks_usec()

var _main: MainScript
var _title: TitleScreen
var _player: Stroller
var _after := After.new()
var _rows: Array[Dictionary] = []
var _frame_began := 0
var _physics_usec := 0
var _physics_began := 0
var _pre_draw := 0
var _shown_at := -1.0
var _her_door := Vector2.ZERO
var _pictures := OS.get_environment("DAY_START_PICTURES")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -LAST
	process_physics_priority = -LAST
	assert("--no-save" in OS.get_cmdline_user_args())
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate() as MainScript
	_main.use_save(GameSave.new("user://day_start_frames.json"))
	var flags := PackedStringArray(["--no-save", "--no-telemetry", "--seed", _env("SEED", "2"), "--no-focus-pause"])
	if _env("DAY", "1") != "1":
		flags.append_array(PackedStringArray(["--day", _env("DAY", "1")]))
	if _env("RECORD", "") != "":
		flags.append("--frame-record")
	_main.configure(RunConfig.parse(flags, "", true))
	add_child(_main)
	_after.process_mode = Node.PROCESS_MODE_ALWAYS
	_after.process_priority = LAST
	add_child(_after)
	_play()

static func _env(key: String, otherwise: String) -> String:
	var said := OS.get_environment("DAY_START_" + key)
	return said if said != "" else otherwise

func _play() -> void:
	while _title == null:
		await get_tree().process_frame
		for child in _main.get_children():
			if child is TitleScreen:
				_title = child
	for _settle in 60:
		await get_tree().process_frame
	_player = _main.find_children("*", "Stroller", true, false)[0] as Stroller
	_her_door = _player.global_position
	RenderingServer.frame_pre_draw.connect(func() -> void: _pre_draw = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(_on_drawn)
	_title.start_requested.emit(ControlsMode.Mode.TAP, true, ControlsMode.Side.LEFT)

func _physics_process(_delta: float) -> void:
	_physics_began = Time.get_ticks_usec()

func _process(_delta: float) -> void:
	_frame_began = Time.get_ticks_usec()

func _on_drawn() -> void:
	var now := Time.get_ticks_usec()
	var camera := get_viewport().get_camera_2d()
	var layer := _main.get_node_or_null("Hud") as CanvasLayer
	var shot := _main.get_node_or_null("OpeningShot") as OpeningShot
	var row := {
		"seconds": now / 1000000.0,
		"frame_ms": 0.0,
		"physics_ms": (_frame_began - _physics_began) / 1000.0 if _physics_began else 0.0,
		"process_ms": (_after.at - _frame_began) / 1000.0,
		"predraw_ms": (_pre_draw - _after.at) / 1000.0,
		"render_ms": (now - _pre_draw) / 1000.0,
		"camera_x": camera.get_screen_center_position().x if camera else 0.0,
		"camera_y": camera.get_screen_center_position().y if camera else 0.0,
		"zoom": camera.zoom.x if camera else 0.0,
		"camera": camera.name if camera else &"",
		"her_x": _player.global_position.x,
		"her_y": _player.global_position.y,
		"she_shows": _player.visible,
		"hud_shows": (layer.get_node("Root") as Control).modulate.a if layer and layer.visible else 0.0,
		"shot": shot != null and shot.is_running(),
	}
	if not _rows.is_empty():
		row["frame_ms"] = (now / 1000000.0 - (_rows[-1]["seconds"] as float)) * 1000.0
	_physics_began = 0
	_rows.append(row)
	var seconds: float = row["seconds"]
	if _pictures != "":
		# Each picture is a sixtieth of a second of the game, however long it took to save.
		seconds = _rows.size() / 60.0
		row["seconds"] = seconds
	var near_her_door := camera != null and camera.get_screen_center_position().distance_to(_her_door) < 700.0
	if _pictures != "" and near_her_door and not _title.visible:
		get_viewport().get_texture().get_image().save_jpg("%s/frame-%05d.jpg" % [_pictures, _rows.size()], 0.92)
	if _shown_at < 0.0 and _player.is_in_group("player"):
		_shown_at = seconds
	if _shown_at >= 0.0 and not _player.is_led():
		var stand := _env("STAND", "")
		if stand == "":
			_hold(_player.facing_direction())
		elif seconds - _shown_at >= float(stand):
			Input.action_press(&"move_down")
	if _shown_at >= 0.0 and seconds - _shown_at > float(_env("AFTER", "4")):
		_write()

func _hold(facing: Vector2) -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		if Input.is_action_pressed(action):
			return
	Input.action_press(&"move_right" if facing.x > 0.0 else &"move_left")

func _write() -> void:
	RenderingServer.frame_post_draw.disconnect(_on_drawn)
	var before := float(_env("BEFORE", "2"))
	var file := FileAccess.open(_env("CSV", "user://day_start.csv"), FileAccess.WRITE)
	file.store_line(",".join(PackedStringArray(_rows[0].keys())))
	var longest := 0.0
	for row in _rows:
		row["seconds"] = (row["seconds"] as float) - _shown_at
		if row["seconds"] < -before:
			continue
		if row["seconds"] >= -0.6:
			longest = maxf(longest, row["frame_ms"])
		file.store_line(",".join(PackedStringArray(row.values().map(func(v: Variant) -> String:
				return "%.3f" % v if v is float else str(v)))))
	file.close()
	print("[DayStart] the longest frame from 0.6 s before play begins: %.1f ms" % longest)
	get_tree().quit()
