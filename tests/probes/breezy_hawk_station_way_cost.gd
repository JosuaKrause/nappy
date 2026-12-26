extends RefCounted
## **What the morning neighbor's way costs in milliseconds** (`StationWay`): the dawn's field and first
## way, and the worst re-plan. Not a suite: it prints rather than asserts, so a number is read beside
## `tools/machine-quiet.py`. Run by name:
##
##     tools/test.sh probes/breezy_hawk_station_way_cost.gd | grep '^SW '
##
## Per city (seed and day) it prints the dawn (`lay_the_way()`), then the re-plans asked from eight
## points spread along the way: with a body across the next stretch of it ("shut"), and with the
## door's pavement shut so no way is found ("none", which spends `StationWay.REPLAN_EXPANSIONS`), asked
## from each of the points. The last line gives the median and the longest of all the "none" asks.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const CITIES: Array[Vector2i] = [Vector2i(4242, 5), Vector2i(77, 9), Vector2i(90210, 3),
		Vector2i(12, 3), Vector2i(13, 5), Vector2i(33, 7)]
const RUN_SEED := 2
const OWNER := 904

func run(t: TestRunner) -> void:
	var worst_replan := 0.0
	var worst_dawn := 0.0
	var found_nothing: Array[float] = []
	for pick in CITIES:
		var run := RunCity.started_run(RUN_SEED)
		var city := RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, CityGenerator.generate(pick.x, Lattices.game()))
		var state := CityState.new()
		state.begin_day(city.map().plans_by_block(), pick.y)
		city.start_day(state, pick.y, _rng(pick, "closures"))
		RunCity.events(city).start_day(DaySpec.for_day(pick.y), _rng(pick, "events"), [],
				city.map().doorstep_world_position())
		var map := city.map()
		var way := StationWay.new(map, Mover.on_foot(9.0))
		var start := map.doorstep_world_position() + Vector2(48.0, 0.0)
		var began := Time.get_ticks_usec()
		var laid := way.lay_the_way(start)
		var dawn := float(Time.get_ticks_usec() - began) / 1000.0
		worst_dawn = maxf(worst_dawn, dawn)
		var shut_worst := 0.0
		var points := _along(laid)
		for k in points.size() - 1:
			var tile := map.world_to_tile(points[k].lerp(points[k + 1], 0.5))
			var body: Array[Vector2i] = [tile]
			map.obstruct_tiles(OWNER, body)
			began = Time.get_ticks_usec()
			var again := way.way_from(points[k])
			shut_worst = maxf(shut_worst, float(Time.get_ticks_usec() - began) / 1000.0)
			map.release_obstruction(OWNER)
			if again.is_empty():
				print("SW   (no way from point %d)" % k)
		map.obstruct_tiles(OWNER, map.rect_tiles(map.power_station_door_tiles()))
		var none := 0.0
		for point in points.slice(0, points.size() - 1):
			began = Time.get_ticks_usec()
			var nothing := way.way_from(point).is_empty()
			var took := float(Time.get_ticks_usec() - began) / 1000.0
			if nothing:
				found_nothing.append(took)
				none = maxf(none, took)
		map.release_obstruction(OWNER)
		worst_replan = maxf(worst_replan, maxf(shut_worst, none))
		print("SW seed %d day %d: dawn %.1f ms, %d corners, reaches %s; re-plan with a body across: worst %.1f ms; none found: worst %.1f ms"
				% [pick.x, pick.y, dawn, laid.size(), way.reaches_the_door(), shut_worst, none])
		city.free()
	found_nothing.sort()
	print("SW %d asks that find nothing, bound %d tiles: median %.1f ms, longest %.1f ms" % [found_nothing.size(),
			StationWay.REPLAN_EXPANSIONS, found_nothing[found_nothing.size() / 2], found_nothing.back()])
	print("SW worst dawn %.1f ms, worst re-plan %.1f ms" % [worst_dawn, worst_replan])
	t.check(worst_dawn > 0.0, "the way was timed")

## Eight points spread along the way's length.
func _along(way: PackedVector2Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 8:
		var at := float(k) / 8.0 * float(way.size() - 1)
		var from := way[floori(at)]
		var to := way[mini(floori(at) + 1, way.size() - 1)]
		points.append(from.lerp(to, at - floor(at)))
	points.append(way[way.size() - 1])
	return points

func _rng(pick: Vector2i, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [pick.x, pick.y, stream])
	return rng
