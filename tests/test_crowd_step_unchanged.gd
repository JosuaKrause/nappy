extends RefCounted
## The crowd with the clear-ground lookup moves every agent exactly as the crowd without it.
##
## **A combined suite on real cities, because the guarantee is the whole tick's**: a lookup kept
## from the map's layers, the day's events standing bodies on them, the crowd's scans and every
## agent's step are one chain, and a suite of one of them cannot see another's change move an agent.
## The crowd stepped with the lookup and without it (every agent asks its kind about every tile, as
## an agent built by hand does) is the same crowd, tick for tick, on both seeds and both days, with
## a body stood on the street and taken off again part-way through; and the lookup says clear only
## where a walker's and a car's own predicate says the way is open. The comparison is with the
## crowd of the same revision, so it holds across every change to the crowd that keeps the lookup
## and the kinds in agreement, and fails for any that does not. The lookup's own answers are
## `test_clear_ground.gd`'s.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
## Day 1 is the densest crowd; day 9 has the region wall, so huts for walkers and gates for cars.
const DAYS: Array[int] = [1, 9]
const SEEDS: Array[int] = [4242, 24757]
## The ticks a run steps, and after which of them its digest is read.
const MARKS: Array[int] = [60, 120, 180]
## A body stands on the street from the first of these ticks until the second, in the runs that
## stand one.
const BODY_FROM := 70
const BODY_UNTIL := 130
## Positions are read to a sixteenth of a pixel, so that the last bit of a sum a platform rounds its
## own way is not what a digest says.
const GRAIN := 16.0

func run(t: TestRunner) -> void:
	for city_seed in SEEDS:
		var map := CityGenerator.generate(city_seed, Lattices.game())
		var run := RunCity.started_run(city_seed)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		for day in DAYS:
			var key := "%d:%d" % [city_seed, day]
			var plain := _run_the_day(city, city_seed, day, true, false)
			t.check(plain.size() == MARKS.size() and plain == _run_the_day(city, city_seed, day, false, false),
					"%s: a crowd that looks the clear ground up moves exactly as one that asks "
					% key + "every tile its kind (%d digests)" % plain.size())
			var with_a_body := _run_the_day(city, city_seed, day, true, true)
			var without_the_lookup := _run_the_day(city, city_seed, day, false, true)
			t.check(with_a_body == without_the_lookup,
					"%s: a crowd that looks the clear ground up moves exactly as one that asks "
					% key + "every tile its kind, with a body standing on the street part-way")
			t.check(with_a_body != plain,
					"%s: the body changed what the crowd did, so the runs above compared "
					% key + "something")
			_test_the_lookup_is_the_kinds_own_answer(t, city, city_seed, day, key)
		city.free()

## Starts `day` on `city` with a crowd of its own fixed seed and steps it `MARKS.back()` ticks, a
## hand's breadth ahead of her doorstep, with or without the clear-ground lookup, and with a body on
## the street between `BODY_FROM` and `BODY_UNTIL` if `with_a_body`. Answers the digests after
## `MARKS`.
func _run_the_day(city: City, city_seed: int, day: int, with_the_lookup: bool,
		with_a_body: bool) -> Array[String]:
	var map := city.map()
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var closures := RandomNumberGenerator.new()
	closures.seed = hash("step-closures:%d:%d" % [city_seed, day])
	city.start_day(state, day, closures)
	var events := RandomNumberGenerator.new()
	events.seed = hash("step-events:%d:%d" % [city_seed, day])
	var consumed: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(day), events, consumed)
	var crowd := RunCity.crowd(city)
	crowd.use_clear_ground(ClearGround.new() if with_the_lookup else null)
	var at := map.doorstep_world_position()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("step-crowd:%d:%d" % [city_seed, day])
	crowd.start_day(day, rng, at)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd.use_focus(FakeCrowdFocus.new(at))
	var chain := PackedByteArray()
	chain.resize(32)
	var digests: Array[String] = []
	var owner := 77
	for tick in range(1, MARKS.back() + 1):
		if with_a_body and tick == BODY_FROM:
			map.obstruct_tiles(owner, _tiles_ahead_of_the_crowd(crowd, map))
		if with_a_body and tick == BODY_UNTIL:
			map.release_obstruction(owner)
		crowd.step(STEP)
		chain = _chained(chain, crowd)
		if MARKS.has(tick):
			digests.append(chain.hex_encode().substr(0, 12))
	map.release_obstruction(owner)
	return digests

## A tile two ahead of each of the first twenty agents, along the way each is walking or driving:
## ground they are about to scan, so that a body there is something a scan can find.
func _tiles_ahead_of_the_crowd(crowd: Crowd, map: CityMap) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var agents := crowd.agents()
	for i in mini(20, agents.size()):
		var agent := agents[i]
		var ahead := agent.position + agent.heading() * 2.0 * float(Tuning.TILE_SIZE)
		var tile := map.world_to_tile(ahead)
		if map.in_bounds(tile) and map.is_street(tile) and not tiles.has(tile):
			tiles.append(tile)
	return tiles

## The running digest: the one before it and every agent's position, in the crowd's own order.
func _chained(previous: PackedByteArray, crowd: Crowd) -> PackedByteArray:
	var state := PackedInt32Array()
	for agent in crowd.agents():
		state.append(roundi(agent.position.x * GRAIN))
		state.append(roundi(agent.position.y * GRAIN))
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(previous)
	context.update(state.to_byte_array())
	return context.finish()

## Where the lookup says the way is clear, a walker's and a car's own predicate says so too, on the
## day's real map with its closures, seals and bodies standing; and a body stood on a tile and
## taken off again moves the answer there and back.
func _test_the_lookup_is_the_kinds_own_answer(t: TestRunner, city: City, city_seed: int,
		day: int, key: String) -> void:
	var map := city.map()
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("step-lookup:%d:%d" % [city_seed, day])
	crowd.use_clear_ground(ClearGround.new())
	crowd.start_day(day, rng, map.doorstep_world_position())
	var walker: WalkerStrategy = null
	var car: CarStrategy = null
	for agent in crowd.agents():
		if walker == null and agent.lane().kind() == CrowdAgent.Kind.WALKER:
			walker = agent.lane().strategy() as WalkerStrategy
		if car == null and agent.lane().kind() == CrowdAgent.Kind.CAR:
			car = agent.lane().strategy() as CarStrategy
	t.check(walker != null and car != null, "%s: a walker and a car to ask" % key)
	var ground := ClearGround.new()
	ground.refresh(map)
	var asked := 0
	var clear := 0
	var disagreed := 0
	for vertical: bool in [true, false]:
		var step := Vector2i.DOWN if vertical else Vector2i.RIGHT
		for y in map.size_in_tiles().y:
			for x in map.size_in_tiles().x:
				var tile := Vector2i(x, y)
				asked += 1
				if ground.clear_run(ClearGround.WALKER, tile - step, step, 1) == 1:
					clear += 1
					if walker.cannot_go_on(vertical, tile):
						disagreed += 1
				var car_kind := ClearGround.CAR_VERTICAL if vertical else ClearGround.CAR_HORIZONTAL
				if ground.clear_run(car_kind, tile - step, step, 1) == 1:
					clear += 1
					if car.cannot_go_on(vertical, tile):
						disagreed += 1
	t.check(clear > asked / 4, "%s: the lookup answered clear for a good part of the map (%d of %d)"
			% [key, clear, asked])
	t.check(disagreed == 0, "%s: no tile the lookup calls clear is one a walker or a car refuses (%d do)"
			% [key, disagreed])
	# A body on a tile and taken off again.
	var tile := Vector2i.ZERO
	for y in map.size_in_tiles().y:
		var found := false
		for x in map.size_in_tiles().x:
			var at := Vector2i(x, y)
			if ground.clear_run(ClearGround.WALKER, at - Vector2i.RIGHT, Vector2i.RIGHT, 1) == 1:
				tile = at
				found = true
				break
		if found:
			break
	var before := ground.clear_run(ClearGround.WALKER, tile - Vector2i.RIGHT, Vector2i.RIGHT, 1)
	map.obstruct_tiles(78, [tile] as Array[Vector2i])
	ground.refresh(map)
	var during := ground.clear_run(ClearGround.WALKER, tile - Vector2i.RIGHT, Vector2i.RIGHT, 1)
	map.release_obstruction(78)
	ground.refresh(map)
	var after := ground.clear_run(ClearGround.WALKER, tile - Vector2i.RIGHT, Vector2i.RIGHT, 1)
	t.check(before == 1 and during == 0 and after == 1,
			"%s: a body stood on a clear tile and taken off again closes it and opens it (%d, %d, %d)"
			% [key, before, during, after])
