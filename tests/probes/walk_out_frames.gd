extends Node
## Evidence for her walk out of her street door (`Stroller.come_from_behind()`): **every drawn frame** of
## the crossing of the wall's foot, with whether she is drawn under the house in it. A frame counts as one
## she is missing from when she is among the street's things (`DrawLayer.Layer.ENTITIES`) while the place
## the engine draws her, between her last two ticks, is not yet past the foot of the wall her door is in,
## so the house sorts over her. The crop of each frame near the foot is saved, to check that count by eye.
##
## A scene that boots the real `scenes/main.tscn` with the title up and answers it as a key press does
## (day 1 plays its opening shot first). Windowed, from the project root, with the output folder in the
## environment, the day in `WALK_OUT_DAY` (3 when unset) and `WALK_OUT_SEALED=1` for the sealed door:
##
##   WALK_OUT_OUTPUT=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 --disable-vsync \
##     res://tests/probes/walk_out_frames.tscn -- --no-save
##
## `--fixed-fps N` makes each drawn frame 1/N second of the game whatever the machine does, so it stands
## for a screen of N Hz against the game's ticks. A fresh checkout first needs `./tools/check.sh`.

const SEED := 4242
## How near the wall's foot, in px, a frame's crop is saved, and how far past it the run goes on.
const NEAR := 12.0
## The crop's size in screen px, around the foot of the wall under her door.
const CROP := Vector2i(200, 260)

const MainScript := preload("res://src/main.gd")

## Her place at the end of each tick, read after her own physics and the walk's.
class Ticks extends Node:
	var _her: Stroller
	var _before := Vector2.ZERO
	var _now := Vector2.ZERO

	func _init(her: Stroller) -> void:
		_her = her
		_before = her.global_position
		_now = her.global_position
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_physics_priority = 1000

	func _physics_process(_delta: float) -> void:
		_before = _now
		_now = _her.global_position

	## Where the engine draws her `into` the way from the last tick but one to the last.
	func drawn(into: float) -> Vector2:
		return _before.lerp(_now, into)

var _main: MainScript
var _title: TitleScreen
var _output := OS.get_environment("WALK_OUT_OUTPUT")
var _day := int(OS.get_environment("WALK_OUT_DAY")) if OS.has_environment("WALK_OUT_DAY") else 3

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	assert(not _output.is_empty() and "--no-save" in OS.get_cmdline_user_args())
	DirAccess.make_dir_recursive_absolute(_output)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate() as MainScript
	_main.use_save(GameSave.new("user://walk_out_frames.json"))
	var flags := PackedStringArray(["--no-save", "--no-telemetry", "--seed", str(SEED),
			"--no-focus-pause"])
	if _day != 1:
		flags.append_array(PackedStringArray(["--day", str(_day)]))
	_main.configure(RunConfig.parse(flags, "", true))
	add_child(_main)
	_record()

func _record() -> void:
	while _title == null:
		await get_tree().process_frame
		for child in _main.get_children():
			if child is TitleScreen:
				_title = child
	for _settle in 30:
		await get_tree().process_frame
	var city := _main.find_children("*", "City", true, false)[0] as City
	var stroller := _main.find_children("*", "Stroller", true, false)[0] as Stroller
	var sealed := OS.get_environment("WALK_OUT_SEALED") == "1"
	var ticks := Ticks.new(stroller)
	add_child(ticks)
	_title.start_requested.emit(ControlsMode.Mode.TAP, true, ControlsMode.Side.LEFT)
	var street := DrawLayer.Layer.ENTITIES - DrawLayer.Layer.GROUND
	var doorway := city.home_door().doorway()
	var foot := doorway.end.y
	var frame := 0
	var missing := 0
	var past := 0
	var limit := 60 * 200
	var lines: Array[String] = []
	while past < 40 and limit > 0:
		limit -= 1
		# Read and saved once the frame is drawn, so every frame is one of the run's.
		await RenderingServer.frame_post_draw
		var opening := _main.get_node_or_null("DoorOpening") as DoorOpening
		if opening == null:
			continue
		# Set here since a dawn puts the day's own door back over one set before it.
		if sealed and city.home_door().picture == City.OPEN_DOOR_TEXTURE:
			city.home_door().picture = City.SEALED_OPEN_DOOR_TEXTURE
		var into := Engine.get_physics_interpolation_fraction()
		var at := ticks.drawn(into)
		var under := stroller.visible and stroller.z_index == street and at.y <= foot
		var near := stroller.visible and absf(at.y - foot) <= NEAR
		if stroller.visible and at.y > foot + NEAR:
			past += 1
		if not near and not under:
			continue
		frame += 1
		if under:
			missing += 1
		lines.append("door %s frame %d tick %d into %.3f drawn %.2f tick_place %.2f foot %.1f layer %s%s" % [
				city.home_door().picture,
				frame, Engine.get_physics_frames(), into, at.y, stroller.global_position.y, foot,
				"street" if stroller.z_index == street else "raised",
				"  MISSING" if under else ""])
		var screen := get_viewport().get_canvas_transform() * Vector2(doorway.get_center().x, foot)
		var picture := get_viewport().get_texture().get_image()
		var corner := Vector2i(screen) - Vector2i(CROP.x / 2, CROP.y * 2 / 3)
		picture.get_region(Rect2i(corner, CROP)).save_png("%s/frame-%03d.png" % [_output, frame])
	for line in lines:
		print("[WalkOut] ", line)
	print("[WalkOut] day %d%s: %d frames near the foot, she is missing from %d" % [_day,
			" sealed" if sealed else "", frame, missing])
	get_tree().quit()
