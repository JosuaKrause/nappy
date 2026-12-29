extends RefCounted
## Measurement probe for misty-rabbit: how long something that leaves stands against a wall, and whether a change to
## the departure alters the way of one that gets away. Not a suite: it prints rather than asserting, so it lives under
## `tests/probes/` and runs only by name:
##
##     MISTY_RABBIT_MODE=places tools/test.sh probes/misty_rabbit_leaving_at_walls.gd
##     MISTY_RABBIT_MODE=departures MISTY_RABBIT_OUT=/a/folder/before tools/test.sh probes/misty_rabbit_leaving_at_walls.gd
##
## Two cities (seeds 4242 and 1) on day 5, the day started by the events' manager with every body of it standing.
## Each thing watched is an `EventInstance` of its own on that map, stepped by itself 30 times a second, so a run is
## the same every time on the same code.
##
## The modes (`MISTY_RABBIT_MODE`, both where it is not set):
## - **places**: the seven places the review of #2774 named, where a dog stayed stuck: a dog put there leaving, with
##   her where the review said she stood or, where it did not, at `ROUND` points round it;
## - **departures**: for every row that leaves, the same `STARTS` seeded pairs of her and it, it leaving from there
##   while she stands.
##
## **Standing** is a tick of a departure, not spent facing her, in which it covers under a quarter of its step
## (`Navigator.reaches()`'s measure). With `MISTY_RABBIT_OUT` set, one line per departure is written there with a hash
## of its whole way, so two runs on two states of the code are compared line by line.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const SEEDS: Array[int] = [4242, 1]
const DAY := 5
const ROUND := 360
const STARTS := 100
## How long a departure is followed at the most, in seconds.
const FOLLOWED := 30.0

## The review's places: the city, where the dog stood, and where she stood where it was said.
const PLACES: Array[Array] = [
	[4242, Vector2(6485, 4785), Vector2(6416, 4447)],
	[4242, Vector2(6274, 1660), Vector2.INF],
	[4242, Vector2(6479, 4162), Vector2.INF],
	[1, Vector2(4746, 417), Vector2(4816, 222)],
	[1, Vector2(4746, 417), Vector2.INF],
	[1, Vector2(4451, 6094), Vector2.INF],
	[1, Vector2(4168, 3206), Vector2.INF],
	[1, Vector2(6486, 6397), Vector2.INF],
]

## What one departure did: how long it stood in all and at the longest unbroken, how long it lasted, a hash of
## its way, and where it stood longest.
class Way:
	extends RefCounted
	var standing := 0.0
	var longest := 0.0
	var lasted := 0.0
	var way := 0
	var at := Vector2.INF
	var _now := 0.0
	var _points := PackedVector2Array()

	func tick(from: Vector2, to: Vector2, speed: float) -> void:
		lasted += STEP
		_points.append(to.snappedf(0.01))
		if from.distance_to(to) >= speed * STEP * 0.25:
			_now = 0.0
			return
		_now += STEP
		standing += STEP
		if _now > longest:
			longest = _now
			at = to

	func close() -> void:
		way = hash(_points)

	func line() -> String:
		return "%.3f %.3f %.3f %d" % [longest, standing, lasted, way]

var _lines: PackedStringArray = []

func run(t: TestRunner) -> void:
	for city_seed in SEEDS:
		_one_city(t, city_seed)
	var out := OS.get_environment("MISTY_RABBIT_OUT")
	if out != "":
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string("\n".join(_lines) + "\n")
		file.close()
	t.check(true, "printed")

func _one_city(t: TestRunner, city_seed: int) -> void:
	var run_state := RunCity.started_run(city_seed)
	run_state.header().set_day(DAY)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run_state, CityGenerator.generate(city_seed, Lattices.game()), RunCity.new_builder())
	var events := RunCity.events(city)
	events.set_physics_process(false)
	# Every body of the day stands, wherever she is.
	events.stream_within(INF)
	var spec := DaySpec.for_day(DAY)
	RigStreets.begin(city.streets(), city.map(), spec)
	var rng := RandomNumberGenerator.new()
	rng.seed = city_seed
	var consumed: Array[String] = []
	var start := CrowdLanes.arterial_pavement(city.map())
	start.y = city.map().world_size().y * 0.5
	events.start_day(spec, rng, consumed, start)
	events.stream_around(start)
	var map := city.map()
	var mode := OS.get_environment("MISTY_RABBIT_MODE")
	var began := Time.get_ticks_msec()
	if mode == "" or mode == "places":
		_places(t, map, city_seed)
	if mode == "" or mode == "departures":
		_departures(t, map, city_seed)
	print("MR TOOK %d: %d ms" % [city_seed, Time.get_ticks_msec() - began])
	city.free()

## An instance of `row` of its own on `map`, told where she is by `where`.
func _stand(t: TestRunner, map: CityMap, row: EventDef, at: Vector2, where: WhereSheIs) -> EventInstance:
	var thing := EventInstance.new()
	thing.setup(row, at, PackedVector2Array(), Vector2.RIGHT, EventSurroundings.new().reading(Shipped.rows())
			.in_the_city(map).moving_by(Navigator.new(map)).hearing(where).drawing_nothing())
	t.add_child(thing)
	thing.set_process(false)
	thing.set_physics_process(false)
	return thing

## A dog (or `row`) put down at `at` and leaving from her at `her`, followed until it is gone.
func _leave(t: TestRunner, map: CityMap, row: EventDef, at: Vector2, her: Vector2) -> Way:
	var where := WhereSheIs.new()
	where.tell(her)
	var thing := _stand(t, map, row, at, where)
	thing.give_up_the_chase()
	var way := Way.new()
	for _tick in int(FOLLOWED / STEP):
		if thing.is_gone() or not thing.is_on_its_way_out():
			break
		var from := thing.global_position
		var facing := thing.is_facing_her_shut_off()
		thing.step(STEP)
		if not facing and not thing.is_gone():
			way.tick(from, thing.global_position, thing.departure_speed())
	way.close()
	thing.free()
	return way

func _dog() -> EventDef:
	return Shipped.rows().by_id("charging_dog").for_day(DAY)

func _places(t: TestRunner, map: CityMap, city_seed: int) -> void:
	for place: Array in PLACES:
		if int(place[0]) != city_seed:
			continue
		var at: Vector2 = place[1]
		var hers: Array[Vector2] = []
		if (place[2] as Vector2) != Vector2.INF:
			hers.append(place[2])
		else:
			for i in ROUND:
				hers.append(at + Vector2.from_angle(TAU * i / ROUND) * 150.0)
		var worst := Way.new()
		var held := 0
		var from := Vector2.ZERO
		for i in hers.size():
			var way := _leave(t, map, _dog(), at, hers[i])
			_lines.append("place %d %d,%d %d: %s" % [city_seed, at.x, at.y, i, way.line()])
			held += int(way.longest > 1.0)
			if way.longest >= worst.longest:
				worst = way
				from = hers[i]
		print("MR PLACE %d (%d, %d): of %d ways %d stand over 1s; the worst %.2fs standing of %.2fs, at %s from her %s" % [
				city_seed, at.x, at.y, hers.size(), held, worst.longest, worst.lasted, worst.at, from])

func _departures(t: TestRunner, map: CityMap, city_seed: int) -> void:
	var total := 0
	for base in CatalogueRows.every():
		var row := base.for_day(DAY)
		if row.departure_speed() <= 0.0 or row.leaves_behind() != "":
			continue
		var walks := EventInstance.mover_for(row)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("misty-rabbit:%d:%s" % [city_seed, row.id()])
		var asked := 0
		var slow := 0
		var over_one := 0
		var over_five := 0
		var size := map.size_in_tiles()
		while asked < STARTS:
			var tile := Vector2i(rng.randi_range(0, size.x - 1), rng.randi_range(0, size.y - 1))
			var turn := rng.randf_range(0.0, TAU)
			var gap := rng.randf_range(40.0, 250.0)
			var at := map.tile_to_world(tile) + Vector2(rng.randf_range(-15.0, 15.0), rng.randf_range(-15.0, 15.0))
			var her := at + Vector2.from_angle(turn) * gap
			if not map.passable(map.world_to_tile(at), walks) or map.tile_at(map.world_to_tile(her)) \
					!= GameEnums.TileType.SIDEWALK:
				continue
			asked += 1
			var way := _leave(t, map, row, at, her)
			_lines.append("row %d %s %d %d,%d: %s" % [city_seed, row.id(), asked, at.x, at.y, way.line()])
			slow += int(way.longest > 0.0)
			over_one += int(way.longest > 1.0)
			over_five += int(way.longest > 5.0)
		total += asked
		print("MR ROW %d %s: %d departures, %d stand at all, %d over 1s, %d over 5s" % [city_seed, row.id(), asked,
				slow, over_one, over_five])
	print("MR ROWS %d: %d departures" % [city_seed, total])
