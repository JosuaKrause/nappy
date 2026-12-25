extends RefCounted
## Evidence probe for the crane that shuts a street, as the running game stands it (`City`, `StreetFilling.crane()`, `CraneLoadSprite`):
## a day booted, one more street closed by a crane, its other events, the crowd and the thoughts taken off. She walks up against the
## barriers from either end on either sidewalk until she is stopped, a picture of each, `<end>-<sidewalk>.png`. With `CLIP` (seconds) she
## walks up to the right end on the upper sidewalk and stands there, a picture every three ticks, `clip-<number>.png`; run it at a fixed
## 60 pictures a second and the clip's pace is the game's.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to, `SEED` the city (4242), `AT` how many streets
## that would do are passed over first.
##
##     SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_the_crane_in_the_game.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const TICKS_A_PICTURE := 3
## How far from the middle of the street she walks, and how far from the barrier she sets off.
const BESIDE := 76.0
const FROM := 150.0

var _city: City
var _her: Stroller

func run(t: TestRunner) -> void:
	var city_seed := int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 4242
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(city_seed))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_the_crane_in_the_game.json",
			["--seed", str(city_seed), "--day", "1", "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var closure := RoadClosure.new(RoadClosure.Kind.CRANE, _street())
	print("CRANE %s" % closure.street_words())
	_city.map().close_streets([closure] as Array[RoadClosure])
	# Stood after the day is built, so inside a window of its own: the crane's pages load as it enters the tree.
	seat.sitting.atlas().open_loading_window(AtlasLibrary.MOMENT_DAY_BRIEF)
	_city._stand_what_shuts_the_streets([closure] as Array[RoadClosure], [] as Array[RoadDugUp])
	seat.sitting.atlas().close_loading_window()
	var mouths := closure.mouth_centres(_city.map())
	if OS.has_environment("CLIP"):
		await _walk_up(t, mouths[1] + Vector2(FROM, -BESIDE), Vector2.LEFT, 0)
		for n in ceili(float(OS.get_environment("CLIP")) * 60.0 / TICKS_A_PICTURE):
			_her.set_physics_process(n < 30)
			await _pass(t, TICKS_A_PICTURE)
			await _save(t, "clip-%03d" % n)
	else:
		for n in 2:
			var out := Vector2.RIGHT if n == 1 else Vector2.LEFT
			for side: float in [-1.0, 1.0]:
				await _walk_up(t, mouths[n] + out * FROM + Vector2(0.0, side * BESIDE), -out, 150)
				var named := "%s-%s" % ["right" if n == 1 else "left", "upper" if side < 0.0 else "lower"]
				print("STOPPED %s %.1f px from the middle of the barriers" % [named, absf(_her.global_position.x - mouths[n].x)])
				await _save(t, named)
	Input.action_release(&"move_left")
	Input.action_release(&"move_right")
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _walk_up(t: TestRunner, from: Vector2, way: Vector2, ticks: int) -> void:
	Input.action_release(&"move_left")
	Input.action_release(&"move_right")
	_her.set_physics_process(true)
	_her.reset_at(from, way)
	await _pass(t, 90)
	RunCity.crowd(_city).clear()
	for other: EventInstance in RunCity.events(_city).instances().duplicate():
		RunCity.events(_city).retire(other)
	Input.action_press(&"move_right" if way.x > 0.0 else &"move_left")
	await _pass(t, ticks)

func _street() -> StreetNetwork.Segment:
	var over := int(OS.get_environment("AT"))
	for street in _city.map().street_network().segments():
		if _city.map().has_street(street.key()) and RoadClosure.takes_a_crane(_city.map(), street) \
				and street.a.x > 1 and street.a.y > 1 and not _city.map().held_streets().has(street.key()) \
				and not _city.map().is_closed(street.tile_rect().get_center()):
			if over == 0:
				return street
			over -= 1
	return null

func _save(t: TestRunner, named: String) -> void:
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).self_modulate.a = 0.0
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), named])

func _pass(t: TestRunner, ticks: int) -> void:
	for n in ticks:
		await t.get_tree().physics_frame
