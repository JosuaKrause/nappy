extends RefCounted
## Evidence probe for the car crash (`CarCrash`) in the running game: a day is booted with its crowd and everything on it, a
## crash the day itself stood is looked up, and she walks past it on one sidewalk with the stroller, by the keys.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to, `SEED` the city (4242), `DAY` the day
## (6), `WAY` the kind of street, `up` or `across`, `SIDE` the sidewalk she takes, `low` (left, upper) or `high`, `AT` which
## of the day's crashes there, with commas (0), `DAYLIGHT` the share of the day's light left (1), `CLIP` how many pictures of 50 ms are
## taken as she walks, and `STAND` has her stand before it at so many px instead.
##
##     SHOTS=<folder> CLIP=80 godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/sunny_trout_past_the_crash.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
## Frames of the game between two pictures: 50 ms at the 60 frames a second of `--fixed-fps 60`.
const FRAMES_A_PICTURE := 3
## How far before the crash she sets out, and how far from the middle of the road she walks, on a street running up and on
## one running across: between the cars and whoever looks on.
const BEFORE_IT := 170.0
const LANE := {"up": 84.0, "across": 68.0}

func run(t: TestRunner) -> void:
	var number := int(_said("SEED", "4242"))
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(number))
	var booted: Boot.Booted = await seat.boot(t, "user://sunny_trout_past_the_crash.json",
			["--seed", str(number), "--day", _said("DAY", "6"), "--player-view", "--no-focus-pause", "--invincible",
			"--daylight", _said("DAYLIGHT", "1.0")])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var her := Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var runs_up := _said("WAY", "up") == "up"
	var there: Array[EventPlan] = []
	for plan in RunCity.events(city).plans():
		if plan.row_id() == "car_accident" and BodyStance.of_plan(city.map(), plan).lies_vertically() != runs_up:
			there.append(plan)
	print("SHOT %d crashes on such a street" % there.size())
	for said: String in _said("AT", "0").split(","):
		if int(said) < there.size():
			await _walk_past(t, city, her, there[int(said)], runs_up, said)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _walk_past(t: TestRunner, city: City, her: Stroller, crash: EventPlan, runs_up: bool, which: String) -> void:
	var middle := BodyStance.of_plan(city.map(), crash).center()
	var over: float = LANE[_said("WAY", "up")] * (-1.0 if _said("SIDE", "high") == "low" else 1.0)
	var before := float(_said("STAND", str(BEFORE_IT)))
	# Up the street, or along it from the left.
	her.reset_at(middle + (Vector2(over, before) if runs_up else Vector2(-before, over)), Vector2.UP if runs_up else Vector2.RIGHT)
	await _pass(t, 120)
	var named := "%s-%s-%s-%s" % [_said("WAY", "up"), _said("SIDE", "high"), _said("DAYLIGHT", "1.0"), which]
	await _save(t, named)
	var key := "move_up" if runs_up else "move_right"
	if not OS.has_environment("STAND"):
		Input.action_press(key)
	# Her pace is read from the second picture on, once she has set off.
	var from := her.global_position
	for n in int(_said("CLIP", "0")):
		for frame in FRAMES_A_PICTURE:
			await t.get_tree().process_frame
		await _save(t, "%s-%04d" % [named, n])
		if n == 1:
			from = her.global_position
	Input.action_release(key)
	print("SHOT in the clip she walks %.1f px a second, in the game %.1f" % [her.global_position.distance_to(from)
			/ maxf(0.05 * (int(_said("CLIP", "0")) - 2), 0.05), Tuning.WALK_SPEED])
	print("SHOT %s: the crash is at tile %s, she is %s from it" % [named, city.map().world_to_tile(middle), her.global_position - middle])

func _said(named: String, otherwise: String) -> String:
	return OS.get_environment(named) if OS.get_environment(named) != "" else otherwise

func _save(t: TestRunner, named: String) -> void:
	# Her thoughts would lie over what the pictures show.
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).visible = false
		(bubble as CanvasItem).self_modulate.a = 0.0
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), named])

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
