extends RefCounted
## `CameraHandover`: a camera that held the view is freed, and the one the view goes to is left
## processing, so its picture follows what it sits on. Both cameras are bare `Camera2D`s, the one
## standing for hers set as `scenes/player/stroller.tscn` sets hers (physics process, smoothed) and
## hung under a plain `Node2D` that walks straight, with physics interpolation on as the project
## has it: the engine stops such a camera processing when it loses the view.

## How far the walker goes each tick, in world px: about her walking pace.
const _STRIDE := 3.0
## How long it walks: three seconds of physics ticks.
const _TICKS := 90

func run(t: TestRunner) -> void:
	await _test_the_camera_the_view_goes_to_processes_and_follows(t)
	_test_a_camera_that_did_not_hold_the_view_is_freed_and_the_view_stays(t)

## The world point the middle of the picture shows, read off the viewport's canvas. **Not the
## camera's `get_screen_center_position()`**, which a camera that has stopped processing still works
## out as its parent moves, without drawing it.
func _pictured(t: TestRunner) -> Vector2:
	var viewport := t.get_viewport()
	return viewport.canvas_transform.affine_inverse() * (viewport.get_visible_rect().size * 0.5)

func _walking_camera(t: TestRunner) -> Camera2D:
	var walker := Node2D.new()
	walker.name = "Walker"
	t.add_child(walker)
	var camera := Camera2D.new()
	camera.name = "Hers"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	walker.add_child(camera)
	camera.make_current()
	return camera

func _other(t: TestRunner) -> Camera2D:
	var camera := Camera2D.new()
	camera.name = "Other"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	t.add_child(camera)
	return camera

func _test_the_camera_the_view_goes_to_processes_and_follows(t: TestRunner) -> void:
	var hers := _walking_camera(t)
	var walker := hers.get_parent() as Node2D
	var other := _other(t)
	other.make_current()
	t.check(not hers.is_physics_processing_internal(),
			"a camera that lost the view has stopped processing, or this checks nothing")
	CameraHandover.retire(other)
	t.check(not is_instance_valid(other), "the camera that goes is freed at once")
	t.check(hers.is_current() and hers.is_physics_processing_internal(),
			"the camera the view goes to is current and processing (%s, %s)"
			% [hers.is_current(), hers.is_physics_processing_internal()])
	for _tick in _TICKS:
		await t.get_tree().physics_frame
		walker.global_position.x += _STRIDE
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	# Smoothed at 6 a second, the picture trails a walk at this pace by well under 40 px.
	var behind := walker.global_position.distance_to(_pictured(t))
	t.check(behind < 40.0, "and its picture follows the walk (%.0f px behind after %.0f px)"
			% [behind, _STRIDE * _TICKS])
	walker.free()

func _test_a_camera_that_did_not_hold_the_view_is_freed_and_the_view_stays(t: TestRunner) -> void:
	var hers := _walking_camera(t)
	var other := _other(t)
	CameraHandover.retire(other)
	t.check(not is_instance_valid(other) and t.get_viewport().get_camera_2d() == hers,
			"a camera that did not hold the view goes and the view stays where it was")
	hers.get_parent().free()
