extends RefCounted
## Evidence probe for the fallen house fronts as the running game stands them: a day booted, her put beside the first front that lies in a
## street on each side of a house (`WallFall`), and two captures a side, `<side>-<upper|lower>.png` into `SHOTS`, the lower one 180 px of
## the world further down, so that the gap and the heap are both seen. The crowd is taken off the streets, nothing else is changed. Not a suite.
##
##     SEEDS=4242,7 DAY=9 SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_fallen_front_in_the_game_shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const STEP := 180.0

func run(t: TestRunner) -> void:
	var taken: Dictionary[int, bool] = {}
	for seed_of_it in OS.get_environment("SEEDS").split(","):
		if taken.size() < 4:
			await _take(t, int(seed_of_it), taken)
	t.check(true, "ran")

func _take(t: TestRunner, seed_of_it: int, taken: Dictionary[int, bool]) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(seed_of_it))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_fallen_front.json",
			["--seed", str(seed_of_it), "--day", OS.get_environment("DAY"), "--player-view", "--no-focus-pause", "--invincible"])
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
		var fall := falls.whose_heap_is_at(plan.placed_at())
		if fall == null or taken.has(fall.side()):
			continue
		taken[fall.side()] = true
		var is_beside := fall.side() in [WallFall.Wall.WEST, WallFall.Wall.EAST]
		var stand := Vector2(100.0 if fall.side() == WallFall.Wall.WEST else -100.0, 92.0) if is_beside \
				else Vector2(-122.0, 76.0 if fall.side() == WallFall.Wall.NORTH else -60.0)
		her.reset_at(fall.middle() + stand, Vector2.UP if is_beside else Vector2.RIGHT)
		await _pass(t, 60)
		RunCity.crowd(city).clear()
		var camera := booted.main.get_viewport().get_camera_2d()
		var middle := -90.0 if is_beside else -150.0 if fall.side() == WallFall.Wall.SOUTH else 30.0
		for n in 2:
			camera.offset = fall.middle() + Vector2(0.0, middle + (n - 0.5) * STEP) - her.global_position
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

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
