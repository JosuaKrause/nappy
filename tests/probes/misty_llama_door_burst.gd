extends Node
## Evidence for the door that opens every day (inbox #2153 in misty-llama): a windowed burst of day 3
## starting from the title, drawn frame by frame, so the open door, her appearing below it and the door
## shutting behind her can be seen as they play.
##
## A shot rig cannot reach this start: it skips the title and its clock is the day's own, which stands
## still behind the title and while the door holds the day, so a `--press` never fires. This scene boots
## the real `scenes/main.tscn` on day 3 with the title up, answers the title as a key press does, and
## saves a picture of the viewport every `STEP_SECONDS` of real time, `FRAMES` times. Windowed, from the
## project root, with the output folder in the environment:
##
##   DOOR_BURST_OUTPUT=/tmp/door-burst /Applications/Godot.app/Contents/MacOS/Godot --path . \
##     --resolution 1280x720 --disable-vsync res://tests/probes/misty_llama_door_burst.tscn -- --no-save
##
## A fresh checkout first needs `tools/bake-atlases.sh` and the import pass (`./tools/check.sh`).

## Real seconds between two saved pictures.
const STEP_SECONDS := 0.07
## Pictures saved.
const FRAMES := 36
const SEED := 4242
const DAY := 3

const MainScript := preload("res://src/main.gd")

var _main: MainScript
var _title: TitleScreen
var _output := OS.get_environment("DOOR_BURST_OUTPUT")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	assert(not _output.is_empty() and "--no-save" in OS.get_cmdline_user_args())
	assert(DirAccess.make_dir_recursive_absolute(_output) == OK)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate() as MainScript
	_main.use_save(GameSave.new("user://misty_llama_door_burst.json"))
	_main.configure(RunConfig.parse(PackedStringArray(
			["--no-save", "--no-telemetry", "--seed", str(SEED), "--day", str(DAY)]), "", true))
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
	_title.start_requested.emit(ControlsMode.Mode.TAP, true, ControlsMode.Side.LEFT)
	var next := 0.0
	var started := Time.get_ticks_msec()
	var saved := 0
	while saved < FRAMES:
		await DrawnFrame.wait(get_tree())
		var seconds := float(Time.get_ticks_msec() - started) / 1000.0
		if seconds < next:
			continue
		next = seconds + STEP_SECONDS
		saved += 1
		get_viewport().get_texture().get_image().save_png(
				"%s/frame-%04d.png" % [_output, saved])
	print("[DoorBurst] wrote %d frames to %s" % [saved, _output])
	get_tree().quit()
