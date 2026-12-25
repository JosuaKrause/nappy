extends "res://tests/probes/gentle_otter_whole_encounter.gd"
## **A patrol car met at her own pace**: the encounters `gentle_otter_whole_encounter.gd` stands her still for, on the
## same patrol routes of the same cities, with her going along the street as well: walking to meet the car, walking on
## with it coming from behind her, and answering its man half a second after he is out by running away from him. Run on two builds, the
## lines say what a change of her pace does to them.
##
## The car sets out just out of her view and a little further off, as the director sends it. One line an encounter:
## whether the car let its man out for her, how long after it first shows it is level with her and its man is out, whether
## he reached her, and what the whole encounter lands on her.
## What she sees is the camera's own lead at her pace (`Led` of `coral_rabbit_reaction.gd`), the part that grows
## included where she has been walking.
##
##     tools/test.sh probes/coral_rabbit_police_car.gd
##     CITY=4242 tools/test.sh probes/coral_rabbit_police_car.gd     (one of `SEEDS`)

const Late := preload("res://tests/probes/coral_rabbit_reaction.gd")
const WAYS: Array[String] = ["stands", "walks to meet it", "walks on ahead of it", "walks to meet it, runs from its man"]
## How long after its man is out she answers him, in seconds, and how long an encounter is followed.
const ANSWERS_IN := 0.5
## How much further than just out of her sight the car sets out, in px.
const FURTHER: Array[float] = [0.0, 100.0, 200.0]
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
		var routes: Array[PackedVector2Array] = []
		for route in _patrol_routes(seed_value, map):
			if not routes.has(route):
				routes.append(route)
		for way in WAYS.size():
			for route in routes:
				var along := (route[1] - route[0]).normalized()
				var just_out := _just_out_of_sight(route, along, way)
				for further: float in FURTHER:
					var on := just_out + further
					var at := _beside(map, route[0] + along * on, along) if on < route[0].distance_to(route[1]) else Vector2.INF
					if at != Vector2.INF:
						await _met(t, city, her, hot, route, at, way, seed_value)
		her.free()
		city.free()
	t.check(true, "measured")

## How far down `route` she is, going `way`, with its start just out of her view, in px.
func _just_out_of_sight(route: PackedVector2Array, along: Vector2, way: int) -> float:
	var going := _goes(way, along)
	var facing := going if going != Vector2.ZERO else -along
	var on := 0.0
	while VisibleView.around(Late.Led.new(route[0] + along * on, going * Tuning.WALK_SPEED, facing).centre(), null).sees_any(
			_drawn_at(route[0])):
		on += 8.0
	return on

static func _goes(way: int, drives: Vector2) -> Vector2:
	return [Vector2.ZERO, -drives, drives, -drives][way]

## What is drawn of the car round `at`, about.
static func _drawn_at(at: Vector2) -> Rect2:
	return Rect2(at - Vector2(42.0, 30.0), Vector2(84.0, 60.0))

## One encounter, printed as a `MET` line: the way she goes, the city, whether a man got out, the seconds from the car's
## first showing to its being level with her and to its man being out (-1 where there was none), whether he reached her,
## and what landed.
func _met(t: TestRunner, city: City, her: Stroller, hot: EventDef, route: PackedVector2Array, at: Vector2, way: int,
		seed_value: int) -> void:
	var events := RunCity.events(city)
	events.world.surroundings().stopping_at(null)
	var drives := (route[1] - route[0]).normalized()
	var going := _goes(way, drives)
	var facing := going if going != Vector2.ZERO else -drives
	var velocity := going * Tuning.WALK_SPEED
	her.reset_at(at, facing)
	var camera := Late.Led.new(at, velocity, facing)
	var place := her.get_node("CameraTickPlace") as CameraTickPlace
	place.hold_at(camera.centre())
	events.use_player(her)
	var car := events.spawn_extra(hot, route[0], route)
	var showed := -1.0
	var beside_her := -1.0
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
		if showed < 0.0 and VisibleView.around(camera.centre(), null).sees_any(_drawn_at(car.global_position)):
			showed = now
		if beside_her < 0.0 and showed >= 0.0 and (car.global_position - her.global_position).dot(drives) >= 0.0:
			beside_her = now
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
	print("MET %s | %d | %d | %.2f | %.2f | %d | %.1f | %.1f s, its car %s" % [WAYS[way], seed_value, int(man != null),
			-1.0 if beside_her < 0.0 else beside_her - showed, -1.0 if out_at == INF else out_at - showed, int(reached), landed, now,
			"gone" if car.is_gone() else ("leaving" if car.is_on_its_way_out() else "still there")])
	for instance: EventInstance in events.instances().duplicate():
		events.retire(instance)
	await PhysicsTicks.pass_ticks(t, 1)
