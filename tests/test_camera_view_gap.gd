extends RefCounted
## **The drawn camera never stands further from the view the decisions read than the margin they
## place beyond**, on every drawn frame of the walks that move it most: a steady walk and run, a run
## reversed and turned a quarter, quick left-and-right dodges, and the camera's ease onto a hut and
## back (`Stroller.focus_camera_on()`). A thing placed just out of sight of the view the decisions
## read (`ViewFocus.where()`) is placed beyond that grown by `ViewFocus.margin()`; the picture draws
## the camera on the line through the last two ticks' places, up to about one and a half ticks of its
## travel past the earlier, so a margin that covers a walk and not a run, or a camera that eases, lets
## a thing show at the edge *(olive-hedgehog #598: "I don't want any pop in")*.
##
## **Combined, for a stated reason**: the camera's own step and interpolation, her look-ahead easing
## (`Stroller._update_camera()`), the tick place that holds the step's result (`CameraTickPlace`) and the
## margin law (`VisibleView.margin_after()`) have to agree, and no stand-in has the camera's
## interpolation or the look-ahead; no city is built. A reader that runs before her in the tree stands
## where the day's events do, and reads the focus once a tick as they do. The camera is sampled on
## every drawn frame (the engine's frames come faster than its ticks here), as rendered: the viewport's
## own camera place.
##
## Printed as `GAP` lines: each walk's worst gap, the travel it came with and the factor of that travel
## it needed on its worst frame (the largest factor over every frame of the walk with a travel of a px
## or more), which is where `VisibleView.TRAVEL_FACTOR` comes from.

const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
## Ticks left out at the start of each walk: the camera settling from where it was put.
const SETTLE := 10
const RUN_TICKS := 70

## Reads the focus once a tick, before her in the tree, as the events do.
class Reader:
	extends Node
	var focus: ViewFocus
	var place := Vector2.ZERO
	var margin := 0.0
	var travel := 0.0
	var ticks := 0
	var _last := Vector2.INF

	func _physics_process(_delta: float) -> void:
		place = focus.where()
		margin = focus.margin()
		travel = 0.0 if _last == Vector2.INF else place.distance_to(_last)
		_last = place
		ticks += 1

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	var worst := {}
	for walk: String in ["walk", "run", "reversal", "turn", "dodges", "ease"]:
		var seen := await _walk(t, walk)
		worst[walk] = seen
		t.check(float(seen["excess"]) <= 0.0,
				"%s: on every drawn frame the camera stands within the margin of the view the decisions read "
				% walk + "(worst %.2f px past it, over %d frames)" % [float(seen["excess"]), int(seen["frames"])])
	t.check(int((worst["run"] as Dictionary)["frames"]) > int((worst["run"] as Dictionary)["ticks"]),
			"more than one frame was drawn a tick, or the fractions of a tick were not sampled")

## One walk: her inputs by the tick, every drawn frame's gap checked against what the last tick read.
func _walk(t: TestRunner, walk: String) -> Dictionary:
	var root := Node.new()
	root.name = "GapRig"
	t.add_child(root)
	var reader := Reader.new()
	reader.name = "Reader"
	root.add_child(reader)
	var stroller: Stroller = STROLLER_SCENE.instantiate()
	(stroller.get_node("Baby") as Baby).use_bus(EventBus)
	root.add_child(stroller)
	var camera: Camera2D = stroller.get_node("Camera2D")
	camera.make_current()
	stroller.global_position = Vector2(4000.0, 4000.0)
	camera.reset_smoothing()
	stroller.reset_at(Vector2(4000.0, 4000.0), Vector2.RIGHT)
	reader.focus = StrollerViewFocus.new(stroller)
	var frames := 0
	var worst_gap := 0.0
	var worst_excess := -INF
	var needed := 0.0
	var worst_travel := 0.0
	var eased := false
	while reader.ticks < RUN_TICKS:
		var tick := reader.ticks
		_drive(walk, tick, stroller)
		if walk == "ease" and tick == 20 and not eased:
			eased = true
			stroller.focus_camera_on(stroller.global_position + Vector2(200.0, 120.0))
		if walk == "ease" and tick == 45 and eased:
			eased = false
			stroller.release_camera_focus()
		await t.get_tree().process_frame
		if reader.ticks <= SETTLE:
			continue
		var gap := (camera.get_screen_center_position() - reader.place).abs()
		var most := maxf(gap.x, gap.y)
		frames += 1
		worst_excess = maxf(worst_excess, most - reader.margin)
		if most > worst_gap:
			worst_gap = most
			worst_travel = reader.travel
		if reader.travel > 1.0:
			needed = maxf(needed, (most - VisibleView.MARGIN_FLOOR) / reader.travel)
	TouchControls.set_axis(&"move_left", &"move_right", 0.0)
	TouchControls.set_axis(&"move_up", &"move_down", 0.0)
	Input.action_release("run")
	var ticks := reader.ticks - SETTLE
	print("GAP %s | worst %.2f px with a travel of %.2f px (a factor of %.2f), margin %.2f px there | frames %d over %d ticks" % [
			walk, worst_gap, worst_travel, needed, VisibleView.margin_after(worst_travel), frames, ticks])
	root.free()
	return {"excess": worst_excess, "frames": frames, "ticks": ticks}

## Her inputs on `tick` of `walk`.
func _drive(walk: String, tick: int, _stroller: Stroller) -> void:
	var x := 1.0
	var y := 0.0
	var running := true
	match walk:
		"walk":
			running = false
		"reversal":
			x = 1.0 if tick < RUN_TICKS / 2 else -1.0
		"turn":
			if tick >= RUN_TICKS / 2:
				x = 0.0
				y = 1.0
		"dodges":
			x = 1.0 if (tick / 9) % 2 == 0 else -1.0
		"ease":
			running = false
	TouchControls.set_axis(&"move_left", &"move_right", x)
	TouchControls.set_axis(&"move_up", &"move_down", y)
	if running:
		Input.action_press("run")
	else:
		Input.action_release("run")
