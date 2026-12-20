extends Node
## Evidence for the park's thought on day 1 and day 2 (feathery-sparrow, step A2): the real game booted on the day, her stood
## on the route's line where it enters the last junction box, where the park comes into view, and the viewport saved every
## `STEP_SECONDS` for `FRAMES` frames, so the cloud that goes up (the tree with the arrow on day 1, the tree alone on day 2)
## is seen in the game's own drawing. A shot rig cannot stand her there: `tools/shot.sh --walk` is a walk of its own and not
## the route's. She is put on the tile, not walked there. Windowed, from the project root, with the day and the output folder
## in the environment (the Godot binary is the one `tools/lib_platform.sh`'s `platform_godot` names):
##
##   PARK_VIEW_DAY=1 PARK_VIEW_OUTPUT=/tmp/park-view <godot> --path . --resolution 1280x720 \
##     res://tests/probes/sparrow_park_arrow_view.tscn -- --no-save

const STEP_SECONDS := 0.4
const FRAMES := 12
const SEED := 6

const MainScript := preload("res://src/main.gd")

var _main: MainScript
var _output := OS.get_environment("PARK_VIEW_OUTPUT")
var _day := 2 if OS.get_environment("PARK_VIEW_DAY") == "2" else 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	assert(not _output.is_empty() and "--no-save" in OS.get_cmdline_user_args())
	assert(DirAccess.make_dir_recursive_absolute(_output) == OK)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate() as MainScript
	_main.use_save(GameSave.new("user://sparrow_park_arrow_view.json"))
	_main.configure(RunConfig.parse(PackedStringArray(
			["--no-save", "--no-telemetry", "--seed", str(SEED), "--day", str(_day), "--no-title", "--player-view"]), "", true))
	add_child(_main)
	_record()

## The first node under `from` of class `type`.
func _find(from: Node, type: Variant) -> Node:
	if is_instance_of(from, type):
		return from
	for child in from.get_children():
		var found := _find(child, type)
		if found != null:
			return found
	return null

func _record() -> void:
	var player: Stroller = null
	var city: City = null
	while player == null or city == null:
		await get_tree().process_frame
		player = _find(_main, Stroller) as Stroller
		city = _find(_main, City) as City
	for _settle in 240:
		await get_tree().process_frame
	var walks := TutorialWalks.on(city.map())
	var route := walks.route_for(DaySpec.TutorialWalk.FIRST if _day == 1 else DaySpec.TutorialWalk.SECOND)
	var at := Vector2i(-1, -1)
	var line := route.line_ground()
	for key: Variant in line.keys():
		var tile: Vector2i = key
		var onto := tile + route.way_on(tile)
		if route.way_on(tile) != Vector2i.ZERO and route.way_on(onto) == Vector2i.ZERO and route.runs_over(onto) \
				and route.steps_along(onto) == route.steps_along(tile) + 1 and route.way_to_park(onto) != Vector2i.ZERO \
				and (at.x < 0 or onto < at):
			at = onto
	print("[ParkView] day %d, her stood on %s, the step there %s" % [_day, at, route.way_to_park(at)])
	player.teleport_to(city.map().lattice().grid().middle_of(at))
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
		get_viewport().get_texture().get_image().save_png("%s/frame-%04d.png" % [_output, saved])
	print("[ParkView] wrote %d frames to %s" % [saved, _output])
	get_tree().quit()
