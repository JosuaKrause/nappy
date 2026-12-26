extends "res://tests/crowd_street_rig.gd"
## **What the crowd's tick costs with her at a junction** (the queue entry plush-lark), where the cars near her are asked
## what she means to their way. Two kinds of run, a `TICK` line each, in ms: the whole tick (`Crowd._physics_process()`),
## mean, the dearest one in a hundred and the dearest, and, on a tree whose crowd asks its cars (`Crowd._tell_the_cars_of_her()`),
## the same of a tick's asks alone, done over again after it.
##
## - **a real day**, on six days and with the power out, her walking to and fro over a crosswalk of the main road at a
##   junction in the middle of the city;
## - **a full junction**: four cars in every lane that comes to it, all of them handed a turn there, and put back as they
##   leave, her standing at the corner or walking over.
##
## It reads nothing a tree from before would miss, so the same file runs on `main`. Run it with
## `tools/test.sh probes/plush_lark_tick_cost.gd`; `COST_ONLY=days` or `COST_ONLY=junction` in the environment runs one
## kind alone.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const WARMUP := 60
const WINDOW := 900
## The days asked for: the city's seed, the day, and whether the power is on.
const DAYS: Array[Vector3i] = [Vector3i(4242, 1, 1), Vector3i(31337, 5, 1), Vector3i(777, 9, 1), Vector3i(9001, 11, 1),
		Vector3i(60606, 13, 1), Vector3i(1234567, 14, 1), Vector3i(4242, 9, 0), Vector3i(1234567, 14, 0)]
const HERE := 2

func run(t: TestRunner) -> void:
	var only := OS.get_environment("COST_ONLY")
	if only != "junction":
		for which in DAYS:
			_a_day(t, which)
	if only != "days":
		for walks: bool in [false, true]:
			for main_road: int in [HERE, HERE + 3]:
				var least := Least.new()
				for _again in AGAIN:
					_a_full_junction(t, main_road, walks, least)
				print("TICK a full junction of %s, her %s: %s" % ["the main road" if main_road == HERE else "ordinary streets",
						"walking over" if walks else "at the corner", least.in_words()])
	t.check(true, "ran")

## How often each run is done over: it goes the same way each time, so the least a tick took in any of them is that tick's
## own cost, and what else the machine did meanwhile is out of it.
const AGAIN := 3

## The least each tick of a run took over the times it was done.
class Least extends RefCounted:
	var whole: Array[float] = []
	var asking: Array[float] = []
	var yard: Array[float] = []
	var cars := 0

	static func keep(times: Array[float], tick: int, took: float) -> void:
		if tick == times.size():
			times.append(took)
		else:
			times[tick] = minf(times[tick], took)

	func in_words() -> String:
		return "whole %s, a yard %.3f%s" % [_of(whole), _mean(yard), "; asks %s, %d cars at most" % [_of(asking), cars] if not asking.is_empty() else ""]

	static func _mean(times: Array[float]) -> float:
		var sum := 0.0
		for one in times:
			sum += one
		return sum / times.size()

	static func _of(times: Array[float]) -> String:
		var sorted := times.duplicate()
		sorted.sort()
		return "mean %.2f, 1 in 100 %.2f, dearest %.2f" % [_mean(times), sorted[int(times.size() * 0.99)], sorted[-1]]

func _a_day(t: TestRunner, which: Vector3i) -> void:
	var least := Least.new()
	for _again in AGAIN:
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(2), CityGenerator.generate(which.x, Lattices.game()))
		var map := city.map()
		city.traffic_signals().use_power(which.z == 1)
		var ends := _ends(map.lattice(), map.main_road_corridor(), Tuning.CITY_BLOCKS.y / 2, true)
		var crowd := RunCity.crowd(city)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("plush-lark-tick:%d:%d" % [which.x, which.y])
		crowd.start_day(which.y, rng, ends[0])
		_watch(t, map, crowd, ends, true, least, func() -> void: pass)
		city.free()
	print("TICK day %d of %d, over the main road%s: %s" % [which.y, which.x, "" if which.z == 1 else ", dark", least.in_words()])

## Her two ends, from curb to curb over one of the crosswalks at a corner of junction `corridor`, `row`.
func _ends(lattice: StreetLattice, corridor: int, row: int, over_main: bool) -> Array[Vector2]:
	var up := lattice.up()
	var across := lattice.across()
	var low := Vector2(up.start_px(corridor) + up.sidewalk_px() - 5.0, across.start_px(row) + across.sidewalk_px() - 5.0)
	var further := Vector2(up.road_px() + 10.0, 0.0) if over_main else Vector2(0.0, across.road_px() + 10.0)
	return [low, low + further]

func _a_full_junction(t: TestRunner, main_road: int, walks: bool, least: Least) -> void:
	var map := StreetMap.full(main_road)
	var crowd := a_crowd(t, map)
	crowd.set_physics_process(false)
	var cars: Array[Array] = []
	var keep_them_coming := func() -> void:
		for i in cars.size():
			var car: CrowdAgent = cars[i][0]
			if not is_instance_valid(car) or car.position.distance_to(_middle()) > 420.0:
				cars[i][0] = null
		_fill_up(crowd, cars)
	_watch(t, map, crowd, _ends(map.lattice(), HERE, HERE, true), walks, least, keep_them_coming)
	free_crowd(crowd)

func _middle() -> Vector2:
	return Vector2(Lattices.up().middle_px(HERE), Lattices.across().middle_px(HERE))

## Four cars in every lane that comes to the junction, the ones gone put in again where there is room.
func _fill_up(crowd: Crowd, cars: Array[Array]) -> void:
	if cars.is_empty():
		for vertical: bool in [true, false]:
			for goes: float in [1.0, -1.0]:
				for back in 4:
					cars.append([null, vertical, goes, back])
	for slot in cars:
		if slot[0] != null:
			continue
		var vertical: bool = slot[1]
		var goes: float = slot[2]
		var street := Lattices.game().streets(vertical)
		var crossing := Lattices.game().cross_streets(vertical)
		var edge := crossing.start_px(HERE) if goes > 0.0 else crossing.end_px(HERE)
		var along := edge - goes * (50.0 + 80.0 * float(slot[3]))
		var lane := CrowdLanes.road_lane(street, goes)
		var at := Vector2(CrowdLanes.lane_centre(street, HERE, lane), along) if vertical \
				else Vector2(along, CrowdLanes.lane_centre(street, HERE, lane))
		if cars.any(func(other: Array) -> bool: return other[0] != null and (other[0] as CrowdAgent).position.distance_to(at) < 75.0):
			continue
		var placed := crowd.add_recipe_actor("car-%d" % crowd.agent_count(), CrowdAgent.Kind.CAR, at,
				Vector2(0.0, goes) if vertical else Vector2(goes, 0.0), 150.0, 1)
		if placed["error"] != "":
			continue
		var car: CrowdAgent = placed["actor"]
		var turning := 1.0 if int(slot[3]) % 2 == 0 else -1.0
		var turn := CarTurn.into_an_arm(Lattices.game(), vertical, goes, HERE, car.position.x if vertical else car.position.y, HERE,
				CrowdLanes.road_lane(crossing, turning), turning, Vector2i(HERE, HERE), TheCar.footprint())
		car.take_the_turn(turn, maxf(0.0, (turn.entry_point_along() - along) * goes))
		slot[0] = car

## A fixed piece of work, the same on every tree: what the machine makes of it just before a tick says how fast it was then,
## so two runs are compared by their share of it.
func _a_yard(map: CityMap) -> void:
	var seen := 0
	for i in 1500:
		var at := Vector2(100.0 + i, 100.0 + (i % 40) * 32.0)
		if Tile.is_road(map.tile_at(map.world_to_tile(at))):
			seen += 1

func _watch(t: TestRunner, map: CityMap, crowd: Crowd, ends: Array[Vector2], walks: bool, least: Least, before_each: Callable) -> void:
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.reset_at(ends[0], ends[0].direction_to(ends[1]))
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	var asks := crowd.has_method("_tell_the_cars_of_her")
	var toward := 1
	var waits := 0
	for tick in WARMUP + WINDOW:
		before_each.call()
		var going := Vector2.ZERO
		if walks and waits <= 0:
			var left := ends[toward] - her.global_position
			if left.length() <= Tuning.WALK_SPEED * STEP:
				toward = 1 - toward
				waits = 60
			else:
				going = left.normalized() * Tuning.WALK_SPEED
				her.reset_at(her.global_position + going * STEP, going.normalized())
		waits -= 1
		her.velocity = going
		var began := Time.get_ticks_usec()
		_a_yard(map)
		var yard := float(Time.get_ticks_usec() - began) / 1000.0
		began = Time.get_ticks_usec()
		crowd._physics_process(STEP)
		var took := float(Time.get_ticks_usec() - began) / 1000.0
		if tick < WARMUP:
			continue
		Least.keep(least.whole, tick - WARMUP, took)
		Least.keep(least.yard, tick - WARMUP, yard)
		if asks:
			var cars := crowd.agents().filter(func(agent: CrowdAgent) -> bool: return agent.lane().kind() == CrowdAgent.Kind.CAR)
			var whose_turn: int = crowd.get("_asks_from")
			began = Time.get_ticks_usec()
			crowd.call("_tell_the_cars_of_her", 0.0)
			Least.keep(least.asking, tick - WARMUP, float(Time.get_ticks_usec() - began) / 1000.0)
			crowd.set("_asks_from", whose_turn)
			least.cars = maxi(least.cars, cars.size())
	crowd.use_player(null)
	crowd.use_focus(null)
	her.free()
