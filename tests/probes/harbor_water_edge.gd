extends RefCounted
## Whether the sea is whole at the picture's edges while she walks and runs along the promenade and down to it: the real game at the
## pace of pictures it is started with, every picture read for the engine's clear color south of the wall's foot, and the stretch the
## water was drawn over held against the view the picture was drawn with. It prints a line a way, and asserts that nothing is missing.
## Not a suite: it needs a display.
##
##     godot --path . --resolution 1280x720 --fixed-fps 15 res://tests/tests.tscn -- probes/harbor_water_edge.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SECONDS := 4.0
## The world px west and east of the bridge's middle, and north of the map's edge, she sets out from on each way, and the actions held.
const WAYS: Dictionary[String, Array] = {
	"runs east": [Vector2(232.0, 22.0), ["move_right", "run"]], "runs west": [Vector2(1500.0, 22.0), ["move_left", "run"]],
	"walks east": [Vector2(232.0, 22.0), ["move_right"]], "runs south": [Vector2(480.0, 420.0), ["move_down", "run"]],
}

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(4242))
	var booted: Boot.Booted = await seat.boot(t, "user://harbor_edge.json",
			["--seed", "4242", "--day", "1", "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var her := Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	RunCity.crowd(city).clear()
	var events := RunCity.events(city)
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	var water := city.find_children("*", "HarborWater", true, false)[0] as HarborWater
	var clear: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	var edge := city.bridge_world_position()
	for way: String in WAYS:
		var off: Vector2 = WAYS[way][0]
		her.reset_at(edge + Vector2(off.x, -off.y), Vector2.RIGHT)
		for frame in 8:
			await t.get_tree().process_frame
		var from := her.global_position
		var actions: Array = WAYS[way][1]
		for action: String in actions:
			Input.action_press(action)
		var pictures := 0
		var drawn := 0
		var whole := 0
		var missing := 0
		var widest := 0
		var highest := 0
		var left_out := 0
		var moments := {}
		var began := city.scenery_ground.elapsed()
		while city.scenery_ground.elapsed() - began < SECONDS:
			await t.get_tree().process_frame
			await RenderingServer.frame_post_draw
			pictures += 1
			drawn += water.pictures_drawn()
			whole += int(water.pictures_drawn() == HarborWater.SIZES.size())
			moments[water._moment] = true
			var transform := t.get_viewport().get_canvas_transform()
			var view := transform.affine_inverse() * Rect2(Vector2.ZERO, t.get_viewport().get_visible_rect().size)
			if view.end.y <= water.foot():
				continue
			left_out += int(not water._covers(water._shown, view))
			var image := t.get_viewport().get_texture().get_image()
			var scale := float(image.get_width()) / t.get_viewport().get_visible_rect().size.x
			var top := ceili((transform * Vector2(0.0, water.foot())).y * scale) + 2
			var wide := 0
			for x in image.get_width():
				wide += int(_is_clear(image, x, top, clear) and _is_clear(image, x, (top + image.get_height()) / 2, clear))
			var high := 0
			for y in range(top, image.get_height()):
				high += int(_is_clear(image, image.get_width() / 2, y, clear) and _is_clear(image, image.get_width() / 3, y, clear))
			missing += int(wide > 0 or high > 0)
			widest = maxi(widest, wide)
			highest = maxi(highest, high)
		for action: String in actions:
			Input.action_release(action)
		print("EDGE %d a second, she %s, %.0f px: %d pictures, %d with sea missing (%d px wide, %d high at most), %d past what was drawn; %.1f moments a second, %.1f of the water's pictures a frame, %d frames drew all"
				% [roundi(pictures / SECONDS), way, from.distance_to(her.global_position), pictures, missing, widest, highest, left_out,
				moments.size() / SECONDS, float(drawn) / pictures, whole])
		t.check(missing == 0 and left_out == 0, "the sea is whole as she %s" % way)
	booted.free_all()
	seat.end()

func _is_clear(image: Image, x: int, y: int, clear: Color) -> bool:
	return y >= image.get_height() or image.get_pixel(x, y).is_equal_approx(Color(clear, 1.0)) \
			or absf(image.get_pixel(x, y).r - clear.r) + absf(image.get_pixel(x, y).g - clear.g) + absf(image.get_pixel(x, y).b - clear.b) < 0.02
