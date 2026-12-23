extends RefCounted
## Measurement probe for the lead that grows the longer she keeps going one way (the entry
## crisp-sparrow, `--lead-grows`): how far the picture reaches ahead of her and behind her once it is
## whole, how fast the view moves over her at a turn, about-turn and stop, and how far a few short
## steps to the side move it. Not a suite; it asserts nothing and runs only by name:
##
##     tools/test.sh probes/crisp_sparrow_lead_grows.gd
##
## The real `Stroller` and its drawn camera, walked by the movement keys. A `REACH` line is from her
## feet to the picture's edge, after a walk long enough for the lead to be whole. A `MOVE` line is the
## fastest the view moves over her, and speeds up, over the three seconds after one change. A `STEPS`
## line is the furthest the view leaves where it rested while she steps aside and back.

const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const STRENGTHS: Array[float] = [0.0, 40.0, 80.0]
const SETTLE := 300

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	for strength in STRENGTHS:
		for way: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			await _reach(t, strength, way)
		for turn: Array in [[Vector2.RIGHT, Vector2.UP], [Vector2.UP, Vector2.ZERO],
				[Vector2.RIGHT, Vector2.LEFT], [Vector2.UP, Vector2.DOWN], [Vector2.RIGHT, Vector2.ZERO]]:
			var from: Vector2 = turn[0]
			var to: Vector2 = turn[1]
			await _turn(t, strength, from, to)
		await _steps(t, strength)
	t.check(true, "a probe asserts nothing")

func _rig(t: TestRunner, strength: float) -> Stroller:
	var stroller: Stroller = STROLLER_SCENE.instantiate()
	(stroller.get_node("Baby") as Baby).use_bus(EventBus)
	stroller.use_lead_growth(strength)
	t.add_child(stroller)
	stroller.camera().make_current()
	stroller.global_position = Vector2(4000.0, 4000.0)
	stroller.camera().reset_smoothing()
	stroller.reset_at(Vector2(4000.0, 4000.0), Vector2.RIGHT)
	return stroller

func _press(way: Vector2) -> void:
	TouchControls.set_axis(&"move_left", &"move_right", way.x)
	TouchControls.set_axis(&"move_up", &"move_down", way.y)

## The view's centre from her, on this tick.
func _view(stroller: Stroller) -> Vector2:
	return stroller.camera().get_screen_center_position() - stroller.global_position

func _walk(t: TestRunner, way: Vector2, ticks: int) -> void:
	_press(way)
	for i in ticks:
		await t.get_tree().physics_frame

func _reach(t: TestRunner, strength: float, way: Vector2) -> void:
	var stroller := _rig(t, strength)
	await _walk(t, way, SETTLE)
	var from_her := _view(stroller)
	var half := Tuning.VIEW_HALF_EXTENT
	var side := half.x if way.x != 0.0 else half.y
	print("REACH %.0f %s | ahead %.1f px, behind %.1f px" % [strength, _word(way),
			side + from_her.dot(way), side - from_her.dot(way)])
	_press(Vector2.ZERO)
	stroller.free()

func _turn(t: TestRunner, strength: float, from: Vector2, to: Vector2) -> void:
	var stroller := _rig(t, strength)
	await _walk(t, from, SETTLE)
	_press(to)
	var last := _view(stroller)
	var speed := 0.0
	var top_speed := 0.0
	var top_change := 0.0
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	for i in 180:
		await t.get_tree().physics_frame
		var now := _view(stroller)
		var next := now.distance_to(last) / tick
		top_speed = maxf(top_speed, next)
		top_change = maxf(top_change, absf(next - speed) / tick)
		speed = next
		last = now
	print("MOVE %.0f %s to %s | %.0f px/s at most, changes %.0f px/s2 at most" % [strength,
			_word(from), _word(to), top_speed, top_change])
	_press(Vector2.ZERO)
	stroller.free()

## Walking across, then four short steps to the side and back, as round a person.
func _steps(t: TestRunner, strength: float) -> void:
	var stroller := _rig(t, strength)
	await _walk(t, Vector2.RIGHT, SETTLE)
	var rest := _view(stroller)
	var furthest := Vector2.ZERO
	var ways: Array[Vector2] = [Vector2(1.0, -1.0).normalized(), Vector2.RIGHT,
			Vector2(1.0, 1.0).normalized(), Vector2.RIGHT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN,
			Vector2.RIGHT]
	for way in ways:
		_press(way)
		for i in 18:
			await t.get_tree().physics_frame
			furthest = furthest.max((_view(stroller) - rest).abs())
	print("STEPS %.0f | the view moves %.1f px across and %.1f up or down at most" % [strength,
			furthest.x, furthest.y])
	_press(Vector2.ZERO)
	stroller.free()

static func _word(way: Vector2) -> String:
	if way == Vector2.ZERO:
		return "stop"
	if way == Vector2.UP:
		return "up"
	if way == Vector2.DOWN:
		return "down"
	return "right" if way == Vector2.RIGHT else "left"
