extends RefCounted
## Takes the pictures of a car's caret as the car drives out of the tunnel at her, in the running game: she is put into its
## lane 40 px south of the map's edge once a car is well inside, the camera led north as when she walks that way. One picture
## a tick, named by how far the car's nose is from the map's edge. Copied to `tests/probes/` for a run; it is no suite, and the
## README beside it has the command. `SHOTS` is the folder the captures go to.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(4242))
	var args: Array[String] = ["--seed", "4242", "--day", "3", "--player-view", "--no-title", "--no-focus-pause",
			"--invincible"]
	var booted: Boot.Booted = await seat.boot(t, "user://caret_shots.json", args)
	var city := Boot.city(booted.main)
	var her := Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var mouth := city.tunnel_world_position()
	var events := RunCity.events(city)
	her.set_physics_process(false)
	her.reset_at(mouth + Vector2(-104.0, 40.0), Vector2.UP)
	her.camera().offset = Vector2(0.0, -70.0)
	var stands_in := false
	for tick in 3000:
		await t.get_tree().physics_frame
		for plan: EventPlan in events.plans():
			if plan.is_placed() and plan.placed_at().distance_to(mouth) < 1300.0:
				plan.spend()
		for one: EventInstance in events.instances().duplicate():
			if one.global_position.distance_to(mouth) < 1300.0:
				events.retire(one)
		for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
			(bubble as CanvasItem).visible = false
		var nose := -INF
		var car_x := 0.0
		for car: CrowdAgent in RunCity.crowd(city).agents():
			var from := car.global_position - mouth
			if car.is_car() and car.heading().y > 0.9 and absf(from.x) < 90.0 and from.y < 90.0 and from.y > -400.0 and from.y > nose:
				nose = from.y
				car_x = from.x
		if tick < 200 or nose == -INF:
			continue
		nose += TheCar.half_length(Vector2.DOWN)
		if not stands_in:
			if nose < -230.0 or nose > -140.0:
				continue
			stands_in = true
			her.reset_at(mouth + Vector2(car_x, 40.0), Vector2.UP)
			her.camera().offset = Vector2(0.0, -70.0)
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png("%s/caret-%04d-nose%+04d.png" % [OS.get_environment("SHOTS"), tick, int(nose)])
		if nose > 30.0:
			break
	booted.free_all()
	seat.end()
	t.check(true, "ran")
