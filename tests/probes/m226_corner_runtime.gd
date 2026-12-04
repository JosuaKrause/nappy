extends Node
## Observe a normal main scene driven only by existing dev flags. No gameplay state is changed.
## The same scene may be run headlessly for preflight or with --screenshot for the evidence burst.
##
## A fresh checkout first needs `tools/bake-atlases.sh` and the import pass, which `./tools/check.sh` runs (through `godot_import`); without them the run prints parse errors and hangs.
## It is a scene, not a suite (`tools/test.sh` calls `run()` on a suite and finds none here), run with
## the engine directly, headless, from the project root; the one command that reaches both states:
##
##   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . res://tests/probes/m226_corner_runtime.tscn -- \
##     --no-save --no-title --seed 4242 --day 6 --day-length 40 --invincible --controls joystick \
##     --force charging_dog 3 --walk 20@135@ --frame-trace --after 20
##
## What each flag is for: `--controls joystick` puts the on-screen controls' covered corners in force;
## `--force charging_dog 3` hands out a charging dog every 3 s; `--walk 20@135@` walks her 20 s south-east
## (bearing 135 degrees), so a dog placed ahead of her comes in over a bottom corner a straight-south
## walk never reaches (its dog stays at x = 0, between the two covered corners); `--frame-trace --after 20`
## is the carrier a `--walk` needs, since no rig walks her on a run with no `--screenshot` or timed
## `--after` (`tools/run.sh` refuses such a line). The run prints `CORNER_RESULT covered=true
## emerged=true` and exits 0 after 12 s; headless is the only mode that quits on its own here.

const DRAWING = preload("res://tests/probes/m226_arrival_timing.gd")
var main: Node
var elapsed := 0.0
var states := {}
var covered := false
var emerged := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	add_child(main)

func _exit_tree() -> void:
	print("CORNER_RESULT covered=%s emerged=%s" % [covered, emerged])

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 12.0 and DisplayServer.get_name() == "headless":
		print("CORNER_RESULT covered=%s emerged=%s" % [covered, emerged])
		get_tree().quit(0 if covered and emerged else 1)
	var player: Stroller = main.get("_player")
	var city: City = main.get("_city")
	var edge: DangerEdge = main.get("_edge")
	if player == null or city == null or edge == null:
		return
	var view := RunCity.events(city).visible_view()
	# The scheme the view was last looked through in: the controls it is handed, while in force.
	var joystick := view.screen_cover() != null and view.screen_cover().is_in_force()
	for instance in RunCity.events(city).instances():
		if instance.row_id() != "charging_dog":
			continue
		var on_camera := false
		var in_visible_area := false
		for part in DRAWING.drawing_parts(instance):
			var world := Rect2(instance.global_position + part.position, part.size)
			on_camera = on_camera or view.camera_view().intersects(world)
			in_visible_area = in_visible_area or view.sees_any(world)
		var badge := false
		for announcement in edge.badges().announcing():
			badge = badge or announcement.logged_name() == "charging_dog"
		var state := "%s/%s/%s" % [on_camera, in_visible_area, badge]
		var id := instance.get_instance_id()
		if states.get(id, "") != state:
			print("CORNER %.3f camera=%s visible=%s badge=%s joystick=%s relative=%s age=%.3f" % [
					elapsed, on_camera, in_visible_area, badge, joystick,
					instance.global_position - view.camera_view().get_center(), instance.age()])
			states[id] = state
		if on_camera and not in_visible_area and badge and joystick:
			covered = true
		if covered and in_visible_area and not badge:
			emerged = true
