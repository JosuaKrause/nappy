extends RefCounted
## Evidence probe for the fallen house fronts as the running game stands them: a day booted, her put beside the first front that lies in a
## street on each side of a house (`WallFall`), and two captures a side, `<side>-<upper|lower>.png` into `SHOTS`, the lower one 180 px of
## the world further down, so that the gap and the heap are both seen, and 60 px toward a house beside the street, so that it is. The crowd
## is taken off the streets, nothing else is changed. It prints what of the street's fixtures stands within 100 px of a heap's middle.
## Not a suite.
##
##     SEEDS=4242,7 DAY=9 SIDES=west,east SHOTS=<folder> [DAYLIGHT=0.1] godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_fallen_front_in_the_game_shots.gd
##
## `DAYLIGHT` is the share of the day that is left, for dusk. With `WALKS=1` and `--write-movie <folder>/f.png` she walks up to the
## heap before a fallen front, is stopped by it and goes along it into the road; `CLIP` lines say the drawn frames that begins and ends at.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const STEP := 180.0

func run(t: TestRunner) -> void:
	var taken: Dictionary[int, bool] = {}
	var wanted := OS.get_environment("SIDES").split(",")
	for wall: int in WallFall.Wall.values():
		if not WallFall.word_for(wall) in wanted:
			taken[wall] = true
	for seed_of_it in OS.get_environment("SEEDS").split(","):
		if taken.size() < 4:
			await _take(t, int(seed_of_it), taken)
	t.check(true, "ran")

func _take(t: TestRunner, seed_of_it: int, taken: Dictionary[int, bool]) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(seed_of_it))
	var flags: Array[String] = ["--seed", str(seed_of_it), "--day", OS.get_environment("DAY"), "--player-view", "--no-focus-pause", "--invincible"]
	if OS.has_environment("DAYLIGHT"):
		flags.append_array(["--daylight", OS.get_environment("DAYLIGHT")])
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_fallen_front.json", flags)
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var her := Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	her.set_physics_process(false)
	var falls := city.fronts().falls()
	for plan: EventPlan in RunCity.events(city).plans():
		if plan.row().look().picture() != EventDef.Look.COLLAPSED_FRONTAGE:
			continue
		var fall := _whose_heap(city, falls, plan)
		if fall == null or taken.has(fall.side()):
			continue
		taken[fall.side()] = true
		for kind: Fixture.Kind in Fixture.Kind.values():
			for fixture in city.map().fixtures().of_kind(kind):
				if fixture.place().distance_to(fall.middle()) < 130.0:
					print("BESIDE %s: %s at %s of its middle" % [WallFall.word_for(fall.side()), Fixture.Kind.keys()[kind], fixture.place() - fall.middle()])
		var is_beside := fall.side() in [WallFall.Wall.WEST, WallFall.Wall.EAST]
		var stand := Vector2(100.0 if fall.side() == WallFall.Wall.WEST else -100.0, 92.0) if is_beside \
				else Vector2(-122.0, 76.0 if fall.side() == WallFall.Wall.NORTH else -60.0)
		her.reset_at(fall.middle() + stand, Vector2.UP if is_beside else Vector2.RIGHT)
		await _pass(t, 60)
		RunCity.crowd(city).clear()
		var camera := booted.main.get_viewport().get_camera_2d()
		var middle := -90.0 if is_beside else -150.0 if fall.side() == WallFall.Wall.SOUTH else 30.0
		var toward := (60.0 if fall.side() == WallFall.Wall.WEST else -60.0) if is_beside else 0.0
		if OS.has_environment("WALKS"):
			await _walk(t, her, camera, fall.middle() + Vector2(0.0, middle + 40.0))
			continue
		for n in 2:
			camera.offset = fall.middle() + Vector2(toward, middle + (n - 0.5) * STEP) - her.global_position
			camera.reset_smoothing()
			await _pass(t, 45)
			for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
				(bubble as CanvasItem).visible = false
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			t.get_viewport().get_texture().get_image().save_png("%s/%s-%s.png"
					% [OS.get_environment("SHOTS"), WallFall.word_for(fall.side()), "lower" if n else "upper"])
		camera.offset = Vector2.ZERO
		print("SHOT %s: seed %d, %s, %d floors, brick %d" % [WallFall.word_for(fall.side()), seed_of_it, fall.middle(), fall.floors(), fall.bricks()])
	booted.free_all()
	seat.end()

## She walks up to the heap, against it and along it into the road, the view standing still round `view`.
func _walk(t: TestRunner, her: Stroller, camera: Camera2D, view: Vector2) -> void:
	her.reset_at(her.global_position + Vector2(-40.0, 0.0), Vector2.RIGHT)
	her.set_physics_process(true)
	# A camera of its own, since hers looks ahead of her.
	var still := Camera2D.new()
	still.zoom = camera.zoom
	still.position = view
	still.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.get_parent().add_child(still)
	still.make_current()
	await _pass(t, 5)
	var from := Engine.get_frames_drawn()
	for held: Array in [["move_right", 55], ["move_down", 75], ["move_right", 35]]:
		Input.action_press(held[0] as String)
		for tick: int in held[1]:
			await t.get_tree().physics_frame
		Input.action_release(held[0] as String)
	print("CLIP %d to %d" % [from, Engine.get_frames_drawn()])
	camera.make_current()
	still.free()

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame

## The wall of `falls` whose heap `plan` is, or null.
func _whose_heap(city: City, falls: FallPlaces, plan: EventPlan) -> WallFall:
	for segment in city.map().street_network().segments():
		for fall in falls.on(segment.key(), 0):
			if fall.middle() == plan.placed_at() and fall.heap() == plan.row().body().loops_as():
				return fall
	return null
