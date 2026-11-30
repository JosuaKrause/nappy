extends RefCounted
## **Whether a way found from home is a tile the flood reaches**, over the days' real ground: the
## claim `ResistanceDirector._reachable_from_home()` rests on when it asks `DayReach.way_from_home()`
## before it asks the flood. Not a suite: it prints rather than asserts. Run by name:
##
##     tools/test.sh probes/reach_way_agrees.gd
##
## Per seed and day 6 to 14, a real city in a run of its own, the day's start and every unit round
## a few places drawn (so the reach has been told what they shut and floods again), then every
## third tile of the map and every tile the day's marks may stand on is asked of both. A line
## `RW` per seed and day says how many tiles each answered for and how many a way found where the
## flood refused (the only direction the director relies on) and the other way round.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS: Array[int] = [4242, 12345]
const DAYS: Array[int] = [6, 7, 8, 9, 10, 11, 12, 13, 14]
const RUN_SEED := 2
## Every how many tiles along each row of the map the whole map is sampled.
const STRIDE := 7

func run(t: TestRunner) -> void:
	var asked := 0
	var way_not_flood := 0
	for seed_value in SEEDS:
		var run := RunCity.started_run(RUN_SEED)
		var city := RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, CityGenerator.generate(seed_value))
		for day in DAYS:
			var counts := _a_day(city, run, seed_value, day)
			asked += counts[0]
			way_not_flood += counts[1]
		city.free()
	print("RW_TOTAL %d tiles asked, %d a way found where the flood refused" % [asked, way_not_flood])
	t.check(asked > 0, "there were tiles asked (%d)" % asked)
	t.check(way_not_flood == 0, "no way is found to a tile the flood refuses (%d)" % way_not_flood)

## Returns [tiles asked, a way found where the flood refused].
func _a_day(city: City, run: RunState, seed_value: int, day: int) -> Array[int]:
	run.header().set_day(day)
	var state := run.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(city.map().plans_by_block(), day)
	city.start_day(state, day, _rng(seed_value, day, "closures"))
	var events := RunCity.events(city)
	events.start_day(DaySpec.for_day(day), _rng(seed_value, day, "events"), [],
			city.map().doorstep_world_position())
	var reach := events.walk_events().reach()
	var map := city.map()
	var size := map.size_in_tiles()
	var tiles: Array[Vector2i] = []
	for y in range(0, size.y, STRIDE):
		for x in range(0, size.x, STRIDE):
			tiles.append(Vector2i(x, y))
	# The ground drawn round a few places, so what the units shut is told to the reach.
	for k in 5:
		var at := map.tile_to_world(Vector2i((size.x * (k + 1)) / 6, (size.y * (k + 1)) / 6))
		events.draw_the_ground_round(at, Tuning.EVENT_DRAW_AHEAD * 3.0)
		if k == 4:
			var fresh := _compare(reach, tiles)
			print("RW seed %d day %d tiles %d flood %d way %d way-not-flood %d flood-not-way %d" % [
					seed_value, day, tiles.size(), fresh[0], fresh[1], fresh[2], fresh[3]])
			return [tiles.size(), fresh[2]]
	return [0, 0]

## [flood-reached, way-found, a way where the flood refused, the flood where no way].
func _compare(reach: DayReach, tiles: Array[Vector2i]) -> Array[int]:
	var flood := 0
	var way := 0
	var way_not_flood := 0
	var flood_not_way := 0
	for tile in tiles:
		var by_flood := reach.reaches(tile)
		var by_way := not reach.way_from_home(tile).is_empty()
		flood += int(by_flood)
		way += int(by_way)
		way_not_flood += int(by_way and not by_flood)
		flood_not_way += int(by_flood and not by_way)
	return [flood, way, way_not_flood, flood_not_way]

func _rng(seed_value: int, day: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [seed_value, day, stream])
	return rng
