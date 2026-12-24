extends "res://tests/probes/gentle_otter_whole_encounter.gd"
## **A patrol car met at her own pace**: the encounters `gentle_otter_whole_encounter.gd` stands her still for, on the
## same patrol routes of the same cities, with her going along the street as well: walking to meet the car, walking on
## with it coming from behind her, and answering its man half a second after he is out by running away from him. Run on two builds, the
## lines say what a change of her pace does to them.
##
## A line gives, for one way she goes: how many encounters, and in how many the car let its man out for her; how
## long before the car is level with her it is first in her view, on average and the least; in how many of them its man
## reached her; and what the whole encounter lands on her, on average and the most.
## What she sees is the camera's own lead at her pace (`Led` of `coral_rabbit_reaction.gd`), the part that grows
## included where she has been walking.
##
##     tools/test.sh probes/coral_rabbit_police_car.gd
##     CITY=4242 tools/test.sh probes/coral_rabbit_police_car.gd     (one of `SEEDS`)

const Late := preload("res://tests/probes/coral_rabbit_reaction.gd")
const WAYS: Array[String] = ["stands", "walks to meet it", "walks on ahead of it", "walks to meet it, runs from its man"]
## How long after its man is out she answers him, in seconds, and how long an encounter is followed.
const ANSWERS_IN := 0.5
const LASTS := 40.0

## Overrides gentle_otter_whole_encounter.run.
func run(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(Shipped.rows().by_id("police_patrol"), Tuning.RESISTANCE_GOAL)
	var asked := OS.get_environment("CITY")
	for seed_value: int in SEEDS:
		if asked != "" and int(asked) != seed_value:
			continue
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 8)
		map.repaint(state)
		var rig := _city_with_her(t, 8, seed_value, map)
		var city: City = rig[0]
		var her: Stroller = rig[1]
		for way in WAYS.size():
			for route: PackedVector2Array in _patrol_routes(seed_value, map).slice(0, ROUTES_PER_CITY):
				var along := (route[1] - route[0]).normalized()
				for fraction: float in FRACTIONS:
					var at := _beside(map, route[0].lerp(route[1], fraction), along)
					if at != Vector2.INF:
						await _met(t, city, her, hot, route, at, way, seed_value)
		her.free()
		city.free()
	t.check(true, "measured")

## One encounter, printed as a `MET` line: the way she goes, the city, whether a man got out, the seconds from the car's first showing to its
## being level with her (-1 where it showed from the start or never came level), whether he reached her, and what landed.
func _met(t: TestRunner, city: City, her: Stroller, hot: EventDef, route: PackedVector2Array, at: Vector2, way: int,
		seed_value: int) -> void:
	var events := RunCity.events(city)
	events.world.surroundings().stopping_at(null)
	var drives := (route[1] - route[0]).normalized()
	var going := [Vector2.ZERO, -drives, drives, -drives][way] as Vector2
	var facing := going if going != Vector2.ZERO else -drives
	var velocity := going * Tuning.WALK_SPEED
	her.reset_at(at, facing)
	var camera := Late.Led.new(at, velocity, facing)
	var place := her.get_node("CameraTickPlace") as CameraTickPlace
	place.hold_at(camera.centre())
	events.use_player(her)
	var car := events.spawn_extra(hot, route[0], route)
	var box := Rect2(-42.0, -30.0, 84.0, 60.0)
	var showed := -1.0
	var from_the_start := VisibleView.around(camera.centre(), null).sees_any(Rect2(box.position + route[0], box.size))
	var level := -1.0
	var man: EventInstance = null
	var out_at := INF
	var reached := false
	var landed := 0.0
	var now := 0.0
	while now < LASTS:
		if way == 3 and is_instance_valid(man) and not man.is_gone() and now >= out_at + ANSWERS_IN:
			velocity = (her.global_position - man.global_position).normalized() * Tuning.RUN_SPEED
		elif way == 3 and now >= out_at + ANSWERS_IN:
			velocity = Vector2.ZERO
		her.velocity = velocity
		her.global_position += velocity * Late.TICK
		camera.step(her.global_position, velocity)
		place.hold_at(camera.centre())
		events.step_what_is_ahead(Late.TICK)
		events.step_the_encounters(Late.TICK)
		now += Late.TICK
		landed += events.excitement_sources().total_at(her.global_position) * Late.TICK
		if showed < 0.0 and VisibleView.around(camera.centre(), null).sees_any(Rect2(box.position + car.global_position, box.size)):
			showed = now
		if level < 0.0 and showed >= 0.0 and (car.global_position - her.global_position).dot(facing) <= 0.0 and facing.dot(drives) < 0.0:
			level = now
		if level < 0.0 and showed >= 0.0 and (car.global_position - her.global_position).dot(facing) >= 0.0 and facing.dot(drives) > 0.0:
			level = now
		if man == null:
			man = MenLetOut.first_of(events, car)
			if man != null:
				out_at = now
		elif is_instance_valid(man) and man.has_stopped_her():
			reached = true
		var he_is_done := man != null and (not is_instance_valid(man) or man.is_gone())
		if car.is_gone() or car.is_on_its_way_out() or (he_is_done and car.global_position.distance_to(her.global_position)
				> hot.heard_within() + 60.0):
			break
	print("MET %s | %d | %d | %.2f | %d | %.1f" % [WAYS[way], seed_value, int(man != null),
			-1.0 if from_the_start or level < 0.0 else level - showed, int(reached), landed])
	for instance: EventInstance in events.instances().duplicate():
		events.retire(instance)
	await PhysicsTicks.pass_ticks(t, 1)
