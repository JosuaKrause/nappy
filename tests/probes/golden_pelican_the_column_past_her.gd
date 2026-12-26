extends RefCounted
## golden-pelican: day 13's three army trucks down the main road past her, over generated cities: whether they strike her,
## and what they land on her, by what she does.
##
## The column is made as `ResistanceHappenings` makes it, in its lane just out of her view, with its badge up for a second
## before (`BADGE`), at `PLACES` along the main road and from both ends, with no crowd and no lights; with
## `COLUMN_WITH_TRAFFIC=1` among day 13's cars and people, under the lights. She is one of `Does`:
## on the sidewalk at the curb beside its lane; in the lane and off it to that curb, half a second after the badge goes up,
## or half a second after the first truck is made; in the lane and staying there; in the lane for `STANDS_FOR` and off it then;
## on the sidewalk until the last has
## passed her and then after it on the road for as long as it is near; or on the sidewalk, and down it the way they come from,
## past them, from half a second after the first is made. Printed for each, over all cities: how many columns,
## how many struck her, the points landed on her (least, middle, most) before any walk gives some back, and how many had
## all three trucks past her within `FOR`; the seconds from the badge until the front of the first was level with her (middle);
## for how long trucks stood in her view, and whether before a red light, behind however many cars, and how many cars of the
## crowd each of the three was made in, the front one first (THE_COLUMN_STOOD), with how far from her each such car was;
## and with the traffic, how many cars stood in that lane behind the column as she had stood `STANDS_FOR` in it, and at the end.
## **It is a measurement, not a test.** Run: tools/test.sh probes/golden_pelican_the_column_past_her.gd  (THE_COLUMN lines);
## with the traffic only `WITH_TRAFFIC` in the first `CITIES_WITH_TRAFFIC` cities, since a crowd's tick is dear;
## `COLUMN_SEEDS=411,733` for other cities.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS: Array[int] = [101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112]
const PLACES: Array[float] = [0.3, 0.42, 0.55, 0.68]
const STEP := 1.0 / 60.0
const BADGE := 1.0
const REACTS := 0.5
const FOR := 24.0
const STANDS_FOR := 10.0
## How long the one who stands and then steps off is watched, and how far behind her the cars are counted, in px.
const FOR_WHO_STEPS_OFF_LATE := 60.0
const COUNTS_BACK := 1400.0
const CITIES_WITH_TRAFFIC := 3
enum Does { AT_THE_CURB, STEPS_OFF_AT_THE_BADGE, STEPS_OFF_AT_THE_TRUCK, STAYS_IN_THE_LANE, STANDS_THEN_STEPS_OFF, FOLLOWS, WALKS_AWAY }
const WITH_TRAFFIC: Array[Does] = [Does.AT_THE_CURB, Does.STANDS_THEN_STEPS_OFF, Does.WALKS_AWAY]

## What the camera shows of the crowd: the square round where she looks (`ScreenCrowdView`).
class _SeenFrom extends CrowdView:
	var _her: Stroller

	func _init(her: Stroller) -> void:
		_her = her

	## Overrides CrowdView.drawn_box.
	func drawn_box() -> Rect2:
		return camera_square().grow(DrawnView.MARGIN)

	## Overrides CrowdView.camera_square.
	func camera_square() -> Rect2:
		return Rect2(Stroller.view_centre_of(_her) - Vector2.ONE * 320.0, Vector2.ONE * 640.0)

func run(t: TestRunner) -> void:
	var columns := {}
	var traffic := OS.get_environment("COLUMN_WITH_TRAFFIC") == "1"
	var ways: Array = WITH_TRAFFIC if traffic else Does.values()
	var seeds: Array = Array(OS.get_environment("COLUMN_SEEDS").split(",", false)).map(func(it: String) -> int: return int(it))
	if seeds.is_empty():
		seeds = SEEDS.slice(0, CITIES_WITH_TRAFFIC if traffic else SEEDS.size())
	for seed_value: int in seeds:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 13)
		map.repaint(state)
		var rig := _city_with_her(t, 13, seed_value, map)
		var city: City = rig[0]
		var her: Stroller = rig[1]
		for does: Does in ways:
			for place in PLACES:
				for going: float in [1.0, -1.0]:
					var played := await _the_column(t, city, her, map, place, going, does)
					if not columns.has(does):
						columns[does] = []
					(columns[does] as Array).append(played)
		her.free()
		city.free()
	for does: Does in ways:
		var played: Array = columns[does]
		var landed: Array[float] = []
		var struck := 0
		var passed := 0
		for one: Dictionary in played:
			landed.append(float(one["landed"]))
			struck += 1 if one["struck"] else 0
			passed += 1 if one["passed"] else 0
		landed.sort()
		var level: Array[float] = []
		var queued := 0
		var queued_at_the_end := 0
		for one: Dictionary in played:
			if float(one["level"]) >= 0.0:
				level.append(float(one["level"]))
			queued += int(one["queued"])
			queued_at_the_end += int(one["queued_at_the_end"])
		level.sort()
		print("THE_COLUMN %s: %d columns, struck her in %d, all past her in %d, landed %.1f / %.1f / %.1f, level with her after %.1f s in %d, cars behind %d then %d" % [Does.keys()[does],
				played.size(), struck, passed, landed[0], landed[landed.size() / 2], landed[-1],
				level[level.size() / 2] if not level.is_empty() else -1.0, level.size(), queued, queued_at_the_end])

func _the_column(t: TestRunner, city: City, her: Stroller, map: CityMap, place: float, going: float, does: Does) -> Dictionary:
	var events := RunCity.events(city)
	if OS.get_environment("COLUMN_WITH_TRAFFIC") != "1":
		events.world.surroundings().stopping_at(null)
	var street := map.lattice().up()
	var spine := map.main_road_corridor()
	var lane_x := CrowdLanes.lane_centre(street, spine, CrowdLanes.road_lane(street, going))
	var curb_side := signf(lane_x - street.middle_px(spine))
	var curb := street.middle_px(spine) + curb_side * street.road_px() * 0.5
	var beside := curb + curb_side * 16.0
	var in_the_lane := does in [Does.STEPS_OFF_AT_THE_BADGE, Does.STEPS_OFF_AT_THE_TRUCK, Does.STAYS_IN_THE_LANE,
			Does.STANDS_THEN_STEPS_OFF]
	her.global_position = Vector2(lane_x if in_the_lane else beside, map.world_size().y * place)
	(her.get_node("CameraTickPlace") as CameraTickPlace).hold_at(Stroller.view_centre_of(her))
	events.use_player(her)
	var def := Shipped.rows().by_id("military_convoy")
	var trucks: Array[EventInstance] = []
	var landed := 0.0
	var struck := false
	var passed := false
	var elapsed := 0.0
	var level := -1.0
	var queued := 0
	var made_on: Array[int] = []
	# For how many truck-seconds a truck within the view's height of her stood, by why, and where each was on the tick before.
	var stood := {}
	var were_at: Dictionary[EventInstance, float] = {}
	var for_all := BADGE + (FOR_WHO_STEPS_OFF_LATE if does == Does.STANDS_THEN_STEPS_OFF else FOR)
	var crowd: Crowd = RunCity.crowd(city) if OS.get_environment("COLUMN_WITH_TRAFFIC") == "1" else null
	if crowd:
		var rng := RandomNumberGenerator.new()
		rng.seed = 13
		crowd.start_day(13, rng, her.global_position)
		crowd.use_focus(FakeCrowdFocus.new(her.global_position))
	while elapsed < for_all and not struck and not (passed and does == Does.STANDS_THEN_STEPS_OFF):
		if trucks.is_empty() and elapsed >= BADGE:
			var front := PendingWarning.in_its_lane(def, her.global_position, Vector2(lane_x, 0.0), Vector2(0.0, going), 24.0,
					map.world_size().y - 24.0, events.visible_view())
			for i in Tuning.COLUMN_TRUCKS:
				trucks.append(events.spawn_warned(def, PackedVector2Array([front - Vector2(0.0, going * Tuning.COLUMN_SPACING * i),
						Vector2(lane_x, map.world_size().y - 24.0 if going > 0.0 else 24.0)])))
				made_on.append(_cars_under(crowd, trucks[-1], her.global_position))
		var walks := Vector2.ZERO
		var from := REACTS + (BADGE if does == Does.STEPS_OFF_AT_THE_TRUCK else 0.0)
		if does == Does.STANDS_THEN_STEPS_OFF:
			from = STANDS_FOR
		if does in [Does.STEPS_OFF_AT_THE_BADGE, Does.STEPS_OFF_AT_THE_TRUCK, Does.STANDS_THEN_STEPS_OFF] and elapsed >= from:
			walks = Vector2(clampf(beside - her.global_position.x, -1.0, 1.0), 0.0)
		elif does == Does.FOLLOWS and passed:
			walks = Vector2(clampf(lane_x - her.global_position.x, -1.0, 1.0), going).normalized()
		elif does == Does.WALKS_AWAY and elapsed >= BADGE + REACTS:
			walks = Vector2(0.0, -going)
		her.velocity = walks * Tuning.WALK_SPEED
		her.global_position += her.velocity * STEP
		events.step_what_is_ahead(STEP)
		events.step_the_encounters(STEP)
		if crowd:
			crowd.step(STEP)
		if elapsed < STANDS_FOR and elapsed + STEP >= STANDS_FOR:
			queued = _cars_that_stand(crowd, lane_x, her.global_position.y, going)
		elapsed += STEP
		landed += events.excitement_sources().total_at(her.global_position) * STEP
		var here := trucks.filter(func(truck: Variant) -> bool: return is_instance_valid(truck))
		for truck: EventInstance in here:
			struck = struck or truck.is_lethal_at(her.global_position)
		for truck: EventInstance in here:
			var at := truck.global_position.y
			var was: float = were_at.get(truck, INF)
			were_at[truck] = at
			if absf(at - her.global_position.y) < Tuning.VIEW_HALF_EXTENT.y and absf(at - was) < 0.01:
				var why := "before a red light" if _is_before_a_red_light(map, events.world.surroundings().lights(),
						Vector2(lane_x, at), going) else "otherwise"
				stood[why] = float(stood.get(why, 0.0)) + STEP
		if level < 0.0 and not trucks.is_empty() and is_instance_valid(trucks[0]) \
				and (trucks[0].global_position.y - her.global_position.y) * going > -def.vehicle_ground().half_length(true):
			level = elapsed
		passed = not trucks.is_empty() and here.all(func(truck: EventInstance) -> bool:
				return (truck.global_position.y - her.global_position.y) * going > 40.0)
	print("THE_COLUMN_STOOD %s at %.2f going %.0f: %s, landed %.0f, made on %s cars" % [Does.keys()[does], place, going, stood, landed,
			made_on])
	var queued_at_the_end := _cars_that_stand(crowd, lane_x, her.global_position.y, going)
	if crowd:
		crowd.clear()
	her.velocity = Vector2.ZERO
	for instance: EventInstance in events.instances().duplicate():
		events.retire(instance)
	await PhysicsTicks.pass_ticks(t, 1)
	return {"landed": landed, "struck": struck, "passed": passed, "level": level, "queued": queued,
			"queued_at_the_end": queued_at_the_end}

## Whether the light at the next junction box from `at` on that way is not green for it, however many cars stand before it there.
func _is_before_a_red_light(map: CityMap, lights: TrafficSignals, at: Vector2, going: float) -> bool:
	if lights == null:
		return false
	for ahead in range(0, int(map.lattice().across().period_px()), 8):
		var box := map.lattice().junction_at(map.world_to_tile(at + Vector2(0.0, going * float(ahead))))
		if box.x >= 0:
			return GiveWay.is_red(lights, box, true)
	return false

## How many of the crowd's cars `truck` is in, as it is made, and each one's way from her at `her` printed.
func _cars_under(crowd: Crowd, truck: EventInstance, her: Vector2) -> int:
	if crowd == null:
		return 0
	var ground := truck.vehicle_ground()
	var it := RoadShare.Car.new(truck.global_position, truck.facing_now(), ground.half_extents(truck.facing_now()))
	var under := crowd.agents().filter(func(agent: CrowdAgent) -> bool:
			return agent.lane().kind() == CrowdAgent.Kind.CAR and it.overlap(agent.global_position, agent.heading(),
					VehicleFootprint.of(VehicleFootprint.CROWD_CAR).half_extents(agent.heading())) > 0.0)
	for agent: CrowdAgent in under:
		print("THE_COLUMN_ON_A_CAR %s from her, the truck %s" % [(agent.global_position - her).round(), (truck.global_position - her).round()])
	return under.size()

## How many of the crowd's cars stand in that lane before her as it is driven, `COUNTS_BACK` px back.
func _cars_that_stand(crowd: Crowd, lane_x: float, her_y: float, going: float) -> int:
	if crowd == null:
		return 0
	var stand := 0
	for agent in crowd.agents():
		var back := (her_y - agent.global_position.y) * going
		if agent.lane().kind() == CrowdAgent.Kind.CAR and agent.speed() < 2.0 and back > 0.0 and back < COUNTS_BACK \
				and absf(agent.global_position.x - lane_x) < 8.0:
			stand += 1
	return stand

## A real city on `map` (the generated map of `seed_value`) in the tree, over a run of its own, its events told
## it is `day`, and a stand-in for her at a sidewalk beside a building, returned as `[city, her]`.
func _city_with_her(t: TestRunner, day: int, seed_value: int, map: CityMap) -> Array:
	var run := RunCity.started_run(seed_value)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map)
	var no_plans: Array[EventPlan] = []
	RunCity.events(city).start_recipe(no_plans, DaySpec.for_day(day), day, Vector2.ZERO)
	# A `Stroller` with the camera the game gives her (not the current one, as the rigs build it), so that the
	# view the events ask "can she see it" of is the game's: `StrollerViewFocus`, her camera's place on the tick.
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.add_to_group("player")
	RunCity.events(city).use_player(her)
	RunCity.events(city).use_view_focus(StrollerViewFocus.new(her))
	if OS.get_environment("COLUMN_WITH_TRAFFIC") == "1":
		RunCity.crowd(city).equip(_SeenFrom.new(her), CrowdTiming.new(), AtlasLibrary.new())
	return [city, her]
