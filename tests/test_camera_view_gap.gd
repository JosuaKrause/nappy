extends RefCounted
## **The drawn camera never stands further from the view the decisions read than the margin they
## place beyond**, on every drawn frame of the walks that move it most: a steady walk and run, a run
## reversed and turned a quarter, quick left-and-right dodges, the camera's ease onto a hut and
## back (`Stroller.focus_camera_on()`) with her standing and running, and the start of a day
## (`Stroller.reset_at()`), where the camera stands at rest until her first step. A thing placed just out of
## sight of the view the decisions read (`ViewFocus.where()`) is placed beyond that grown by `ViewFocus.margin()`; the picture draws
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
## The walks: a steady walk and run, a run reversed, turned a quarter and turned about from down the screen to up, dodges every 9 and every 3
## ticks, the camera's ease onto a hut 200 x 120 px off (she walks on) and its release, the release
## from that hut with her standing and running, a checkpoint's own moves (an ease onto a door 40 x 20 px
## off and, let out on its far side 30 x 15 px on, back onto her) standing, walking and running, and a
## reset (a day's start) with her standing and running at once. **A move of the camera is made as the
## game makes it**: inside the physics tick, after the events have read the view (`Reader`) and before
## her step (`CameraMoves`).
const WALKS: Array[String] = ["walk", "run", "reversal", "turn", "dodges", "dodges_quick", "ease",
		"release_standing", "release_running", "checkpoint_standing", "checkpoint_walking",
		"checkpoint_running", "reset_standing", "reset_running", "about_turn_up"]
## Where a checkpoint's door stands from her, and how far on its far side she is let out.
const DOOR := Vector2(40.0, 20.0)
const LET_OUT := Vector2(30.0, 15.0)
const HUT := Vector2(200.0, 120.0)
## The tick the camera is eased onto a hut on, and the tick it is released on.
const FOCUS_TICK := 20
const RELEASE_TICK := 45
const RESET_TICK := 20
## A travel no camera makes on a tick: the reader's step across a reset, left out of the factors.
const JUMP := 500.0

## Reads the focus once a tick, before her in the tree, as the events do.
class Reader:
	extends Node
	var focus: ViewFocus
	var place := Vector2.ZERO
	var margin := 0.0
	var travel := 0.0
	## How much further the last tick went than the one before (0 where it did not).
	var growth := 0.0
	var ticks := 0
	var _last := Vector2.INF

	func _physics_process(_delta: float) -> void:
		place = focus.where()
		margin = focus.margin()
		var before := travel
		travel = 0.0 if _last == Vector2.INF else place.distance_to(_last)
		growth = maxf(travel - before, 0.0)
		_last = place
		ticks += 1

## Moves her camera inside the tick, between the reader and her in the tree, where the game's events
## make the checkpoint's moves (`EventManager.step_the_doors()`, the last step of the events' tick).
class CameraMoves:
	extends Node
	var walk := ""
	var reader: Reader
	var stroller: Stroller
	var reset_made := -1
	var _eased := false

	func _physics_process(_delta: float) -> void:
		var door := walk.begins_with("checkpoint")
		var focuses := door or walk == "ease" or walk.begins_with("release")
		if focuses and reader.ticks == FOCUS_TICK and not _eased:
			_eased = true
			stroller.focus_camera_on(stroller.global_position + (DOOR if door else HUT))
		if focuses and reader.ticks == RELEASE_TICK and _eased:
			_eased = false
			if door:
				stroller.global_position += LET_OUT
			stroller.release_camera_focus()
		if walk.begins_with("reset") and reader.ticks == RESET_TICK and reset_made < 0:
			reset_made = reader.ticks
			stroller.reset_at(Vector2(6000.0, 3000.0), Vector2.RIGHT)

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	var worst := {}
	for walk: String in WALKS:
		var seen := await _walk(t, walk)
		worst[walk] = seen
		t.check(float(seen["excess"]) <= 0.0,
				"%s: on every drawn frame the camera stands within the margin of the view the decisions read "
				% walk + "(worst %.2f px past it, over %d frames)" % [float(seen["excess"]), int(seen["frames"])])
	t.check(VisibleView.MARGIN_FLOOR >= Stroller.CAMERA_LOOK_AHEAD * Stroller.CAMERA_LOOK_AHEAD_EASE
			/ float(Engine.physics_ticks_per_second),
			"the margin's floor covers the look-ahead's first step from rest")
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
	var moves := CameraMoves.new()
	moves.name = "CameraMoves"
	root.add_child(moves)
	var stroller: Stroller = STROLLER_SCENE.instantiate()
	(stroller.get_node("Baby") as Baby).use_bus(EventBus)
	root.add_child(stroller)
	var camera: Camera2D = stroller.get_node("Camera2D")
	camera.make_current()
	stroller.global_position = Vector2(4000.0, 4000.0)
	camera.reset_smoothing()
	stroller.reset_at(Vector2(4000.0, 4000.0), Vector2.RIGHT)
	reader.focus = StrollerViewFocus.new(stroller)
	moves.walk = walk
	moves.reader = reader
	moves.stroller = stroller
	var frames := 0
	var worst_gap := 0.0
	var worst_excess := -INF
	var needed := 0.0
	var needed_growth := 0.0
	var worst_travel := 0.0
	while reader.ticks < RUN_TICKS:
		var tick := reader.ticks
		_drive(walk, tick, stroller)
		await t.get_tree().process_frame
		# The reset is made inside a tick, after the reader: that tick's decisions read the place before it.
		if reader.ticks <= SETTLE or reader.ticks <= moves.reset_made:
			continue
		var gap := (camera.get_screen_center_position() - reader.place).abs()
		var most := maxf(gap.x, gap.y)
		frames += 1
		worst_excess = maxf(worst_excess, most - reader.margin)
		if most > worst_gap and reader.travel < JUMP:
			worst_gap = most
			worst_travel = reader.travel
		if reader.travel > 1.0 and reader.travel < JUMP:
			needed = maxf(needed, (most - VisibleView.MARGIN_FLOOR) / reader.travel)
		if reader.growth > 0.5 and reader.travel < JUMP:
			needed_growth = maxf(needed_growth, (most - VisibleView.MARGIN_FLOOR
					- VisibleView.TRAVEL_FACTOR * reader.travel) / reader.growth)
	TouchControls.set_axis(&"move_left", &"move_right", 0.0)
	TouchControls.set_axis(&"move_up", &"move_down", 0.0)
	Input.action_release("run")
	var ticks := reader.ticks - SETTLE
	print("GAP %s | worst %.2f px with a travel of %.2f px (a factor of %.2f of travel, %.2f of growth beyond it) | frames %d over %d ticks" % [
			walk, worst_gap, worst_travel, needed, needed_growth, frames, ticks])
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
		"about_turn_up":
			x = 0.0
			y = 1.0 if tick < RUN_TICKS / 2 else -1.0
		"turn":
			if tick >= RUN_TICKS / 2:
				x = 0.0
				y = 1.0
		"dodges":
			x = 1.0 if (tick / 9) % 2 == 0 else -1.0
		"dodges_quick":
			x = 1.0 if (tick / 3) % 2 == 0 else -1.0
		"ease":
			running = false
		"release_standing", "checkpoint_standing", "reset_standing":
			x = 0.0
			running = false
		"checkpoint_walking":
			running = false
		"release_running", "checkpoint_running", "reset_running":
			pass
	TouchControls.set_axis(&"move_left", &"move_right", x)
	TouchControls.set_axis(&"move_up", &"move_down", y)
	if running:
		Input.action_press("run")
	else:
		Input.action_release("run")
