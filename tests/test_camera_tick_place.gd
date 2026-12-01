extends RefCounted
## **`CameraTickPlace` holds the place her camera had after its own step on each tick**, and what that
## is for: the decisions about what she can see read it instead of the drawn camera's place, which
## every drawn frame overwrites with one between two ticks (the camera's physics interpolation).
##
## It stands a real `Camera2D` with its smoothing and interpolation on beside the node, under a
## body that moves a little each tick, the way the stroller carries her camera, since the engine's own
## step and the drawn frame's overwrite are what the node exists for and no stand-in has either. Two
## readers stand where the tree puts the game's two kinds: one before the body (the day's events run
## before her in the tick) and one after the node.

const TICKS := 24
const STEP := Vector2(7.0, 3.0)

## The body the camera rides: moves each tick, as she does.
class Body:
	extends Node2D

	func _physics_process(_delta: float) -> void:
		position += STEP

## Reads what a reader asks each tick, in its own physics step.
class Reader:
	extends Node
	var place: CameraTickPlace
	var camera: Camera2D
	var held: Array[Vector2] = []
	var cameras: Array[Vector2] = []

	func _physics_process(_delta: float) -> void:
		held.append(place.where())
		cameras.append(camera.get_screen_center_position())

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	await _test_the_held_place_is_the_cameras_after_its_step_and_no_drawn_frame_moves_it(t)
	await _test_a_reader_before_the_body_sees_the_place_of_the_tick_before(t)
	await _test_a_camera_put_down_outright_is_held_where_it_stands(t)

## Builds the rig: a reader before the body, the body with its camera and the node after it, and a
## reader after the node. Returns [root, before, after, node, camera].
func _rig(t: TestRunner) -> Array[Node]:
	var root := Node.new()
	root.name = "TickPlaceRig"
	t.add_child(root)
	var before := Reader.new()
	before.name = "Before"
	root.add_child(before)
	var body := Body.new()
	body.name = "Body"
	root.add_child(body)
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	body.add_child(camera)
	camera.make_current()
	var node := CameraTickPlace.new(camera)
	node.name = "CameraTickPlace"
	body.add_child(node)
	var after := Reader.new()
	after.name = "After"
	body.add_child(after)
	before.place = node
	before.camera = camera
	after.place = node
	after.camera = camera
	return [root, before, after, node, camera]

func _test_the_held_place_is_the_cameras_after_its_step_and_no_drawn_frame_moves_it(t: TestRunner) -> void:
	var rig := _rig(t)
	var after: Reader = rig[2]
	var node: CameraTickPlace = rig[3]
	var camera: Camera2D = rig[4]
	var drawn_apart := 0
	var held_unmoved := true
	var margin_follows := true
	while after.held.size() < TICKS:
		await t.get_tree().physics_frame
		await t.get_tree().process_frame
		if after.held.size() < 4:
			continue
		held_unmoved = held_unmoved and node.where() == after.cameras[-1]
		var travel: float = after.held[-1].distance_to(after.held[-2])
		var before_that: float = after.held[-2].distance_to(after.held[-3])
		margin_follows = margin_follows and is_equal_approx(node.margin(),
				VisibleView.margin_after(travel, travel - before_that))
		if not camera.get_screen_center_position().is_equal_approx(after.cameras[-1]):
			drawn_apart += 1
	t.check(after.held == after.cameras,
			"on every tick the held place is what the camera's own step left, read after it")
	t.check(drawn_apart > 0, "the drawn frame does overwrite the camera's own place (%d ticks)" % drawn_apart)
	t.check(held_unmoved, "and the held place is still the tick's after every drawn frame")
	t.check(margin_follows, "the margin is the one the camera's travel on the last tick and its growth give, on every tick")
	(rig[0] as Node).free()

## A reader that runs before the body in the tick, as the day's events do, gets the place the node
## held on the tick before, and a reader after it, this tick's.
func _test_a_reader_before_the_body_sees_the_place_of_the_tick_before(t: TestRunner) -> void:
	var rig := _rig(t)
	var before: Reader = rig[1]
	var after: Reader = rig[2]
	while after.held.size() < TICKS:
		await t.get_tree().physics_frame
	var behind := 0
	var moved := 0
	for i in range(1, mini(before.held.size(), after.held.size())):
		if before.held[i] == after.held[i - 1]:
			behind += 1
		if after.held[i] != after.held[i - 1]:
			moved += 1
	t.check(moved >= TICKS / 2, "the camera travelled, so the order tells something (%d ticks)" % moved)
	t.check(behind == before.held.size() - 1,
			"a reader before the body sees on each tick the place held on the tick before (%d of %d)"
			% [behind, before.held.size() - 1])
	(rig[0] as Node).free()

## Before the first tick the node answers the camera as it stands, and `hold_at()` holds the place a
## camera put somewhere outright is about to stand at, so the next reader does not see the place it left.
func _test_a_camera_put_down_outright_is_held_where_it_stands(t: TestRunner) -> void:
	var rig := _rig(t)
	var node: CameraTickPlace = rig[3]
	var camera: Camera2D = rig[4]
	t.check(node.where() == camera.get_screen_center_position(),
			"before any tick the node answers the camera's place as it stands")
	while (rig[2] as Reader).held.size() < 3:
		await t.get_tree().physics_frame
	var before_the_move := node.where()
	var put := before_the_move + Vector2(5000.0, 0.0)
	node.hold_at(put, 4.0)
	t.check(node.where() == put and is_equal_approx(node.margin(), VisibleView.margin_after(4.0, 4.0)),
			"hold_at() holds the place it is given, with the first step the camera is to make from there")
	node.hold_at(put)
	node.expect_a_step(6.0)
	t.check(is_equal_approx(node.margin(), VisibleView.margin_after(6.0, 6.0)),
			"a step the camera is about to make from standstill is in the margin before it has made it")
	node.hold_at(put)
	while (rig[2] as Reader).held.size() < 5:
		await t.get_tree().physics_frame
	t.check(node.where() != put, "and the next tick holds the camera's own place again")
	(rig[0] as Node).free()
