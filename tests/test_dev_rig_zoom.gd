extends RefCounted
## `DevRig.apply_zoom()` (src/dev/dev_rig.gd), what `--zoom` writes: the picture a camera draws
## is as wide as the zoom it is handed says. Its own suite and no combined one: it needs a camera
## in a tree and nothing else, where `test_dev_rig.gd` builds a generated day.
##
## **A camera standing still does not draw a zoom it was given until it is made to**: her camera
## smooths its position and runs under the project-wide physics interpolation, and once it has
## settled on a spot a new zoom reaches the viewport's canvas transform only when something moves
## the camera. A day she stands still through leaves her camera settled for all of it: a rig's
## day 3 on (days 1 and 2 walk her down the tutorial route, which moves the camera, and a rig
## does not open her door), and a played day behind her door's opening, which is the same
## stillness and has not been run with the flag. So the zoom is read off the viewport, which is
## what is drawn, and never off the camera's own `zoom`.

const STROLLER_ZOOM := 2.0
## Ticks a smoothed camera takes to be at rest on its spot, at `SETTLE_SCALE` times real time.
const SETTLE_TICKS := 30
const SETTLE_SCALE := 8.0

func run(t: TestRunner) -> void:
	await _test_a_settled_camera_draws_the_zoom_it_is_handed(t)
	_test_no_camera_and_a_factor_of_one_change_nothing(t)

## Her camera as the scene authors it (`scenes/player/stroller.tscn`: the physics callback, smoothing
## on, zoom 2), current and settled, then handed `--zoom 0.25`. What is drawn is a quarter of the
## play zoom, at once and a tick later.
func _test_a_settled_camera_draws_the_zoom_it_is_handed(t: TestRunner) -> void:
	var rig := Node2D.new()
	rig.name = "Rig"
	t.add_child(rig)
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.zoom = Vector2.ONE * STROLLER_ZOOM
	rig.add_child(camera)
	camera.make_current()
	rig.global_position = Vector2(2000.0, 2000.0)
	camera.reset_smoothing()
	await PhysicsTicks.pass_ticks(t, SETTLE_TICKS, Callable(), SETTLE_SCALE)
	var viewport := camera.get_viewport()
	t.close_to(viewport.get_canvas_transform().get_scale().x, STROLLER_ZOOM,
			"the camera draws its authored zoom before the flag is applied", 0.001)

	DevRig.apply_zoom(camera, 0.25)
	t.close_to(viewport.get_canvas_transform().get_scale().x, STROLLER_ZOOM * 0.25,
			"the zoom is what is drawn as soon as it is applied", 0.001)
	await PhysicsTicks.pass_ticks(t, 2, Callable(), SETTLE_SCALE)
	t.close_to(viewport.get_canvas_transform().get_scale().x, STROLLER_ZOOM * 0.25,
			"and a standing camera keeps drawing it", 0.001)
	rig.free()

func _test_no_camera_and_a_factor_of_one_change_nothing(t: TestRunner) -> void:
	DevRig.apply_zoom(null, 0.25)
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE * STROLLER_ZOOM
	DevRig.apply_zoom(camera, 1.0)
	t.check(camera.zoom == Vector2.ONE * STROLLER_ZOOM, "a factor of one leaves the zoom as it was")
	camera.free()
