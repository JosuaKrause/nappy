extends Node
## Evidence for her street door at a day's start (`DoorOpening`): every drawn picture from the door's
## opening until `AFTER_PICTURES` after the open beat, so the open door, the first picture she is in and
## the door shut behind her can be read one by one, and a clip cut from them plays at the game's own
## speed.
##
## A shot rig cannot reach this start: it skips the title and its clock is the day's own, which stands
## still behind the title and while the door holds the day, so a `--press` never fires. This scene boots
## the real `scenes/main.tscn` with the title up and answers the title as a key press does. Day 1 plays
## its opening shot first and the pictures begin when its camera reaches the door. Windowed, from the
## project root, with the output folder in the environment, the day in `DOOR_BURST_DAY` (3 when unset)
## and `DOOR_BURST_SEALED=1` for the raid's sealed door:
##
##   DOOR_BURST_OUTPUT=/tmp/door-burst godot --path . --resolution 1280x720 --fixed-fps 60 \
##     --disable-vsync res://tests/probes/misty_llama_door_burst.tscn -- --no-save
##
## `--fixed-fps 60` makes each picture a sixtieth of a second of the game whatever the machine does, two
## to each of the game's physics ticks. A fresh checkout first needs `./tools/check.sh`, which bakes the
## atlases and imports them. Each picture's line in the output says whether the door is still in its
## open beat.

## Pictures saved once the open beat has ended.
const AFTER_PICTURES := 60
const SEED := 4242

const MainScript := preload("res://src/main.gd")

var _main: MainScript
var _title: TitleScreen
var _output := OS.get_environment("DOOR_BURST_OUTPUT")
var _day := int(OS.get_environment("DOOR_BURST_DAY")) if OS.has_environment("DOOR_BURST_DAY") else 3

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	assert(not _output.is_empty() and "--no-save" in OS.get_cmdline_user_args())
	assert(DirAccess.make_dir_recursive_absolute(_output) == OK)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate() as MainScript
	_main.use_save(GameSave.new("user://misty_llama_door_burst.json"))
	var flags := PackedStringArray(["--no-save", "--no-telemetry", "--seed", str(SEED),
			"--no-focus-pause"])
	if _day != 1:
		flags.append_array(PackedStringArray(["--day", str(_day)]))
	_main.configure(RunConfig.parse(flags, "", true))
	add_child(_main)
	_record()

func _record() -> void:
	# The boot is finished once the title stands.
	while _title == null:
		await get_tree().process_frame
		for child in _main.get_children():
			if child is TitleScreen:
				_title = child
	for _settle in 30:
		await get_tree().process_frame
	if OS.get_environment("DOOR_BURST_SEALED") == "1":
		var city := _main.find_children("*", "City", true, false)[0] as City
		city.home_door().picture = City.SEALED_DOOR_TEXTURE
	_title.start_requested.emit(ControlsMode.Mode.TAP, true, ControlsMode.Side.LEFT)
	var saved := 0
	var after := 0
	while after < AFTER_PICTURES:
		# The picture the wait hands back is of the frame the door is read in here, before the wait.
		var opening := _main.get_node_or_null("DoorOpening") as DoorOpening
		var holding := opening != null and opening.is_holding()
		await DrawnFrame.wait(get_tree())
		if saved == 0 and not holding:
			continue
		if not holding:
			after += 1
		saved += 1
		get_viewport().get_texture().get_image().save_png("%s/frame-%04d.png" % [_output, saved])
		print("[DoorBurst] picture %d: %s" % [saved, "open beat" if holding else "she is out"])
	print("[DoorBurst] wrote %d pictures to %s" % [saved, _output])
	get_tree().quit()
