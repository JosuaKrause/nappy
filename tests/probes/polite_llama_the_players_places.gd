extends RefCounted
## **The running game at the two places where the player saw a restaurant's tables stick out past a corner** (seed
## 1608736915, day 3): she is put down on the tile, the day streams in round her and the screen is saved. It prints every
## thing that fills a sidewalk within reach of her: its row, its tile, and how far its middle is from the junction box at
## each end of its street.
##
## The crowd is taken off for the picture.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to, `AT` the tiles she stands on as
## `x,y;x,y`, `LOOK` a fixed shift in px of the camera's view from her (`x,y`). `TABLES_AT` moves the tables nearest her
## along their street, to that many px from the junction box at its end nearer them, for a picture of where a looser rule
## would have stood them; no game does that.
##
##     SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/polite_llama_the_players_places.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 1608736915
const DAY := 3

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var flags: Array[String] = ["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"]
	var booted: Boot.Booted = await seat.boot(t, "user://polite_llama_the_players_places.json", flags)
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var her := Boot.player(booted.main)
	var events := RunCity.events(city)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	her.set_physics_process(false)
	var n := 0
	for spot in OS.get_environment("AT").split(";"):
		n += 1
		var numbers := spot.split(",")
		var tile := Vector2i(int(numbers[0]), int(numbers[1]))
		her.reset_at(city.map().tile_to_world(tile), Vector2.LEFT)
		await _pass(t, 180)
		if OS.get_environment("TABLES_AT") != "":
			_move_the_tables(city.map(), events, her.global_position, float(OS.get_environment("TABLES_AT")))
			await _pass(t, 30)
		# The crowd's people and cars are taken off, so that the pictures show the street and what stands on it.
		RunCity.crowd(city).clear()
		await _pass(t, 2)
		for instance: EventInstance in events.instances():
			if instance.global_position.distance_to(her.global_position) < 400.0:
				_say(city.map(), instance)
		if OS.get_environment("LOOK") != "":
			var look := OS.get_environment("LOOK").split(",")
			var camera := t.get_viewport().get_camera_2d()
			camera.offset = Vector2(float(look[0]), float(look[1]))
			await _pass(t, 5)
		for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
			(bubble as CanvasItem).visible = false
			(bubble as CanvasItem).self_modulate.a = 0.0
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png("%s/place-%d.png" % [OS.get_environment("SHOTS"), n])
		var on_screen := city.get_viewport().get_canvas_transform() * her.global_position
		print("SHOT %d her tile %s on screen %s" % [n, city.map().world_to_tile(her.global_position), on_screen])
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _move_the_tables(map: CityMap, events: EventManager, from: Vector2, from_the_box: float) -> void:
	var nearest: EventInstance = null
	for instance: EventInstance in events.instances():
		if instance.row_id() == "cafe_tables" and (nearest == null
				or instance.global_position.distance_to(from) < nearest.global_position.distance_to(from)):
			nearest = instance
	var at := nearest.global_position
	var vertical := map.corridor_offsets(map.world_to_tile(at)).x >= 0
	var crossing := map.lattice().cross_streets(vertical)
	var into := crossing.into_px(at.y if vertical else at.x)
	var low := into - crossing.width_px()
	var high := crossing.period_px() - into
	var by := from_the_box - low if low < high else high - from_the_box
	events.retire(nearest)
	events.spawn_extra(Shipped.rows().by_id("cafe_tables"), at + (Vector2(0.0, by) if vertical else Vector2(by, 0.0)))

func _say(map: CityMap, instance: EventInstance) -> void:
	var at := instance.global_position
	var tile := map.world_to_tile(at)
	var offsets := map.corridor_offsets(tile)
	if offsets.x < 0 and offsets.y < 0 or offsets.x >= 0 and offsets.y >= 0:
		return
	var vertical := offsets.x >= 0
	var crossing := map.lattice().cross_streets(vertical)
	var into := crossing.into_px(at.y if vertical else at.x)
	print("NEAR %s tile %s %s: %.0fpx from the box at the low end, %.0fpx at the high one" % [instance.row_id(), tile,
			"up" if vertical else "across", into - crossing.width_px(), crossing.period_px() - into])

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
