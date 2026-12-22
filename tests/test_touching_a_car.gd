extends RefCounted
## **She walks, runs and stands against a real crowd car, and it against her**: what the rule of touching a vehicle
## (`VehicleTouch`, `tests/test_vehicle_touch.gd`) comes to on a street. A standing car stops her on every side, the back
## of a driving one does too, its front or its side ends the day whoever moved into whom, and a standing car does not set
## off while she is where it would touch her (inbox #2575 in frosty-elk).
##
## The rule, the car's body, its give-way, the crowd's tick and her own steps are one guarantee between them, so this
## suite stands the real `Stroller`, steered by real input through the engine's physics, beside the real `Crowd` on a
## map with no city round it (the crowd suites' rig, a bare world), and listens to `EventBus.hard_fail_triggered` as the
## game does.

const MapCache := preload("res://tests/city_map_cache.gd")
const RIG := preload("res://tests/test_crowd_bodies.gd")
const HER := preload("res://scenes/player/stroller.tscn")
const SEED := 4242
## What two bodies may overlap by for a tick while the engine parts them, in px.
const PRESSED := 1.5

var _rig := RIG.new()
var _fails: Array[String] = []
var _touch := VehicleTouch.new(GroundShape.segment(11.0, 15.0))

func run(t: TestRunner) -> void:
	var map := MapCache.of(SEED)
	var crowd := _rig.a_crowd(t, map)
	var street: Vector2i = _rig.a_straight_run(map, Lattices.across().block())
	t.check(street.x >= 0, "this map has a straight stretch of ordinary street for a car")
	if street.x >= 0:
		EventBus.hard_fail_triggered.connect(_on_hard_fail)
		var lane: int = CrowdLanes.road_lane(Lattices.up(), 1.0)
		for running: bool in [false, true]:
			for from: Vector2 in [Vector2(60.0, 0.0), Vector2(-60.0, 0.0), Vector2(0.0, 48.0), Vector2(0.0, -48.0)]:
				await _test_a_standing_car_stops_her(t, crowd, map, street, lane, from, running)
			await _test_she_moves_into_a_driving_cars_side(t, crowd, map, street, lane, running)
		await _test_a_driving_cars_back_stops_her(t, crowd, map, street, lane)
		await _test_a_car_drives_into_her(t, crowd, map, street, lane)
		for beside: Vector2 in [Vector2(60.0, 0.0), Vector2(41.0, 0.0), Vector2(0.0, 29.5), Vector2(0.0, -29.5)]:
			await _test_a_standing_car_does_not_set_off(t, crowd, map, street, lane, beside)
		for beside: float in [82.0, -82.0]:
			await _test_a_standing_car_waits_while_she_walks_into_its_side(t, crowd, map, street, lane, beside)
		await _test_a_car_sets_off_with_her_at_its_back(t, crowd, map, street, lane)
		await _test_a_car_does_not_turn_round_onto_her(t, crowd, map, street, lane)
		EventBus.hard_fail_triggered.disconnect(_on_hard_fail)
	_rig.free_crowd(crowd)

func _on_hard_fail(reason: String) -> void:
	_fails.append(reason)

## A car of the run's own on the carriageway of `street`, `tile` tiles into it, going down it at `speed`, in a crowd of
## nobody else (a day started and emptied, as the rig's other suites do).
func _a_car(crowd: Crowd, map: CityMap, street: Vector2i, lane: int, speed: float, tile := 2) -> CrowdAgent:
	crowd.start_day(1, _rng(), Vector2.ZERO)
	crowd.clear()
	return _rig.place_on(crowd, map, CrowdAgent.Kind.CAR, street.x, lane,
			float(street.y + tile) * Tuning.TILE_SIZE, 1.0, true, Lattices.up().sidewalk_lanes(), speed)

func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("touching-a-car:%d" % SEED)
	return rng

## Her, `offset` from `car` along its heading and beside it.
func _her_beside(t: TestRunner, crowd: Crowd, car: CrowdAgent, offset: Vector2) -> Stroller:
	var her: Stroller = HER.instantiate()
	her.set_map(WorldMap.new())
	t.add_child(her)
	her.global_position = car.global_position + offset.rotated(car.heading().angle())
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	crowd.use_bus(EventBus)
	_fails.clear()
	return her

func _done_with(crowd: Crowd, her: Stroller) -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down", "run"]:
		Input.action_release(action)
	crowd.use_player(null)
	crowd.use_focus(null)
	her.free()

## Steers her along `way` on the screen, one of the four ways.
func _steer(way: Vector2, running: bool) -> void:
	Input.action_press("move_right" if way.x > 0.5 else "move_left" if way.x < -0.5 else "move_down" if way.y > 0.5 else "move_up")
	if running:
		Input.action_press("run")

## The least the two were apart over `ticks`, with `car` held standing throughout where `held`; ends with the day.
func _nearest_over(t: TestRunner, car: CrowdAgent, her: Stroller, ticks: int, held: bool) -> float:
	var least := INF
	for tick in ticks:
		if held:
			car.lane().ease_speed_toward(0.0, 1000.0)
		await t.get_tree().physics_frame
		if not _fails.is_empty():
			break
		least = minf(least, _touch.gap(car.global_position, car.heading(), her.ground()))
	return least

func _test_a_standing_car_stops_her(t: TestRunner, crowd: Crowd, map: CityMap, street: Vector2i, lane: int,
		from: Vector2, running: bool) -> void:
	var car := _a_car(crowd, map, street, lane, Tuning.CAR_SPEED.x)
	car.lane().ease_speed_toward(0.0, 1000.0)
	var her := _her_beside(t, crowd, car, from)
	_steer(-from.normalized().rotated(car.heading().angle()), running)
	var least := await _nearest_over(t, car, her, 35, true)
	var told := "%s into a standing car from %s of its middle" % ["running" if running else "walking", from]
	t.check(_fails.is_empty(), "%s ends no day" % told)
	t.check(least > -PRESSED and least < VehicleTouch.TOUCHES_WITHIN, "%s, it stops her there (%.2fpx apart)" % [told, least])
	_done_with(crowd, her)

func _test_she_moves_into_a_driving_cars_side(t: TestRunner, crowd: Crowd, map: CityMap, street: Vector2i,
		lane: int, running: bool) -> void:
	for beside: float in [48.0, -48.0]:
		var car := _a_car(crowd, map, street, lane, Tuning.CAR_SPEED.x)
		var her := _her_beside(t, crowd, car, Vector2(12.0, beside))
		_steer(Vector2(0.0, -signf(beside)).rotated(car.heading().angle()), running)
		await _nearest_over(t, car, her, 45, false)
		t.check(_fails.has("car_strike"), "%s into a driving car's side, %.0fpx to its side, ends the day"
				% ["running" if running else "walking", beside])
		_done_with(crowd, her)

func _test_a_driving_cars_back_stops_her(t: TestRunner, crowd: Crowd, map: CityMap, street: Vector2i,
		lane: int) -> void:
	var car := _a_car(crowd, map, street, lane, Tuning.CAR_SPEED.x)
	var her := _her_beside(t, crowd, car, Vector2(-75.0, 0.0))
	_steer(car.heading(), true)
	var least := await _nearest_over(t, car, her, 90, false)
	t.check(_fails.is_empty(), "running into the back of a car that drives ends no day")
	# The engine moves a body at the tick's end, so a driving car's stands a tick of its travel behind it.
	t.check(least > -PRESSED and least < VehicleTouch.TOUCHES_WITHIN + car.speed() / Engine.physics_ticks_per_second,
			"it stops her there (%.2fpx apart)" % least)
	_done_with(crowd, her)

func _test_a_car_drives_into_her(t: TestRunner, crowd: Crowd, map: CityMap, street: Vector2i, lane: int) -> void:
	for beside: float in [0.0, 20.0, -26.0]:
		var car := _a_car(crowd, map, street, lane, Tuning.CAR_SPEED.x)
		var her := _her_beside(t, crowd, car, Vector2(110.0, beside))
		await _nearest_over(t, car, her, 90, false)
		t.check(_fails.has("car_strike"), "a car that drives into her, %.0fpx beside its line, ends the day" % beside)
		_done_with(crowd, her)

func _test_a_standing_car_does_not_set_off(t: TestRunner, crowd: Crowd, map: CityMap, street: Vector2i, lane: int,
		beside: Vector2) -> void:
	var car := _a_car(crowd, map, street, lane, Tuning.CAR_SPEED.x)
	car.lane().ease_speed_toward(0.0, 1000.0)
	var her := _her_beside(t, crowd, car, beside)
	var stood := car.global_position
	# Together longer than two of the widest road's horns. The engine's own ticks part the two bodies, and the rest
	# need no waiting for.
	await _nearest_over(t, car, her, 40, false)
	for tick in 200:
		crowd._physics_process(1.0 / Engine.physics_ticks_per_second)
	t.check(_fails.is_empty() and car.global_position.distance_to(stood) < 0.5,
			"with her %s of its middle a standing car stays (moved %.1fpx)" % [beside, car.global_position.distance_to(stood)])
	her.global_position += car.heading().orthogonal() * 200.0
	await _nearest_over(t, car, her, 60, false)
	t.check(car.speed() > 0.0, "and it sets off once she is out of its way")
	_done_with(crowd, her)

## A standing car, free to go once she is on her way to its side, does not begin to move as she gets there. In the middle
## of the block, since near a crosswalk it stands for somebody who walks to the road.
func _test_a_standing_car_waits_while_she_walks_into_its_side(t: TestRunner, crowd: Crowd, map: CityMap,
		street: Vector2i, lane: int, beside: float) -> void:
	var car := _a_car(crowd, map, street, lane, Tuning.CAR_SPEED.x, 6)
	car.lane().ease_speed_toward(0.0, 1000.0)
	var her := _her_beside(t, crowd, car, Vector2(0.0, beside))
	var stood := car.global_position
	_steer(Vector2(0.0, -signf(beside)).rotated(car.heading().angle()), false)
	await _nearest_over(t, car, her, 8, true)
	var least := await _nearest_over(t, car, her, 40, false)
	t.check(_fails.is_empty() and car.global_position.distance_to(stood) < 0.5 and least < VehicleTouch.TOUCHES_WITHIN,
			"a standing car waits for her as she walks into its side, %.0fpx to its side (moved %.1fpx, %.2fpx apart)"
			% [beside, car.global_position.distance_to(stood), least])
	_done_with(crowd, her)

func _test_a_car_sets_off_with_her_at_its_back(t: TestRunner, crowd: Crowd, map: CityMap, street: Vector2i,
		lane: int) -> void:
	var car := _a_car(crowd, map, street, lane, Tuning.CAR_SPEED.x)
	car.lane().ease_speed_toward(0.0, 1000.0)
	var her := _her_beside(t, crowd, car, Vector2(-41.0, 0.0))
	await _nearest_over(t, car, her, 60, false)
	t.check(car.speed() > 0.0 and _fails.is_empty(), "a car sets off with her at its back, and ends no day")
	_done_with(crowd, her)

## A body put down over a car's own lane has it turn round where it stands, which slides it over to the other lane. With
## her between the two lanes, clear of it where it stands, it stays, and it turns round once she has gone.
func _test_a_car_does_not_turn_round_onto_her(t: TestRunner, crowd: Crowd, map: CityMap, street: Vector2i,
		lane: int) -> void:
	var car := _a_car(crowd, map, street, lane, Tuning.CAR_SPEED.x)
	car.lane().ease_speed_toward(0.0, 1000.0)
	var her := _her_beside(t, crowd, car, Vector2(0.0, -46.0))
	var stood := car.global_position
	var heading := car.heading()
	var tile := map.world_to_tile(stood)
	var shut: Array[Vector2i] = []
	for along in range(-1, 4):
		shut.append(tile + Vector2i(0, along))
	map.obstruct_tiles(1, shut)
	await _nearest_over(t, car, her, 40, false)
	t.check(_fails.is_empty() and car.global_position.distance_to(stood) < 0.5 and car.heading().is_equal_approx(heading),
			"a car with no road does not turn round onto her (moved %.1fpx)" % car.global_position.distance_to(stood))
	her.global_position += heading * 400.0
	await _nearest_over(t, car, her, 40, false)
	t.check(car.heading().dot(heading) < 0.0 and car.global_position.distance_to(stood) > 20.0,
			"and it turns round to the other lane once she has gone")
	map.clear_day_obstructions()
	_done_with(crowd, her)
