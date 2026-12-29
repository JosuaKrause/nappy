extends RefCounted
## Pictures of places of the running game on day 13: her put at a given point, the drawn street trees, litter and
## crowd taken off, and every event but the roadblocks. `SHOTS` is the folder the pictures go to, `AT` the places she
## stands at (`name,x,y;name,x,y`), `SEED` the run's. Copied to `tests/probes/` for a run, and no suite.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

func run(t: TestRunner) -> void:
	var its_seed := int(OS.get_environment("SEED"))
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(its_seed))
	var flags: Array[String] = ["--seed", str(its_seed), "--day", "13", "--player-view", "--no-focus-pause", "--invincible"]
	var booted: Boot.Booted = await seat.boot(t, "user://gray_goose_shots.json", flags)
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var her := Boot.player(booted.main)
	var events := RunCity.events(city)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	her.set_physics_process(false)
	var map := city.map()
	for plan: EventPlan in events.plans():
		if plan.row_id() != "roadblock" or not plan.is_placed():
			continue
		var at := plan.body_at()
		for light in map.fixtures().of_kind(Fixture.Kind.TRAFFIC_LIGHT):
			if light.place().distance_to(at) < 90.0:
				print("NEAR wall %s light %s in_the_wall %s" % [at, light.place(), plan.is_in_the_wall()])
	var places := OS.get_environment("AT").split(";", false)
	for word in places:
		var parts := word.split(",")
		var spot := Vector2(float(parts[1]), float(parts[2]))
		her.reset_at(spot, Vector2.UP)
		for tick in 120:
			await t.get_tree().physics_frame
		for tree in city.props():
			tree.visible = false
		for litter: Node in city.find_children("*", "CityDecals", true, false):
			(litter as CanvasItem).visible = false
		for other: EventInstance in events.instances().duplicate():
			if other.row().id() != "roadblock":
				events.retire(other)
		RunCity.crowd(city).clear()
		RunCity.crowd(city).set_gates([] as Array[GateState])
		for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
			(bubble as CanvasItem).visible = false
		for tick in 4:
			await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), parts[0]])
		print("SHOT %s her %s" % [parts[0], her.global_position])
	booted.free_all()
	seat.end()
	t.check(true, "ran")
