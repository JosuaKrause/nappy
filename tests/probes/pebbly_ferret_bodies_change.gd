extends RefCounted
## What a body put down or taken away does to the crowd round it (pebbly-ferret). Not a suite: it prints, and one file
## runs on two trees.
##
##     PART=live SEEDS=7,4242 DAYS=2,8,12 tools/test.sh probes/pebbly_ferret_bodies_change.gd
##     PART=cost tools/test.sh probes/pebbly_ferret_bodies_change.gd
##     PART=door SEEDS=1,7 WAITS=0,40 tools/test.sh probes/pebbly_ferret_bodies_change.gd
##
## - `live`: the booted game, day by day, she led at her walk to the farthest calm ground and back for `SECONDS` (90). A
##   `LIVE` line a day: on how many ticks a body changed (`WorldMap.obstruction_version()`), how many agents the crowd
##   had at the least and the most, and who froze.
## - `cost`: the crowd's step round a street corner, on ticks on which a body has changed and on the others, in ms.
## - `door`: day 1's opening shot played to its end after each of `WAITS` ticks of title, she standing at her door for
##   `SECONDS` (30). A `DOOR` line each: how far she was moved, and who froze within 200 px of her.
##
## **Frozen** is somebody on foot who means to walk (`LaneMover.velocity()`), and has not moved for `STILL` seconds.

const MapCache := preload("res://tests/city_map_cache.gd")
const Boot := preload("res://tests/booted_main.gd")
const Seat := preload("res://tests/seat.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const _SCRATCH_SAVE := "user://probe_pebbly_ferret.json"
const STEP := 1.0 / 30.0
const STILL := 3.0
const FASTER := 6

## Who stands still that means to walk, followed tick by tick.
class Frozen extends RefCounted:
	var _was := {}
	var _still := {}
	var _longest := {}
	var _where := {}

	func look(crowd: Crowd, round_here := Vector2.INF) -> void:
		for agent in crowd.agents():
			if agent.is_car() or round_here != Vector2.INF and agent.position.distance_to(round_here) > 200.0:
				continue
			var id := agent.get_instance_id()
			var stands: bool = _was.has(id) and agent.position.distance_to(_was[id] as Vector2) < 0.3 and agent.velocity().length() > 20.0
			_was[id] = agent.position
			_still[id] = (int(_still.get(id, 0)) + 1) if stands else 0
			if int(_still[id]) > int(_longest.get(id, 0)):
				_longest[id] = _still[id]
				_where[id] = agent.position.round()

	func said() -> String:
		var found: Array[String] = []
		for id: int in _longest:
			if int(_longest[id]) * STEP >= STILL:
				found.append("%s for %.1f s" % [_where[id], int(_longest[id]) * STEP])
		return "nobody frozen" if found.is_empty() else "FROZEN %s" % ", ".join(found)

func run(t: TestRunner) -> void:
	match OS.get_environment("PART"):
		"live":
			for city_seed in _chosen("SEEDS", [7, 4242]):
				for day in _chosen("DAYS", [2, 8, 12]):
					await _live(t, city_seed, day)
		"door":
			for city_seed in _chosen("SEEDS", [1, 7, 99, 4242]):
				for wait in _chosen("WAITS", [0, 40, 90, 200]):
					await _door(t, city_seed, wait)
		_:
			_cost(t)
	t.check(true, "measured")

func _chosen(named: String, otherwise: Array[int]) -> Array[int]:
	if not OS.has_environment(named):
		return otherwise
	var chosen: Array[int] = []
	for one in OS.get_environment(named).split(","):
		chosen.append(one.to_int())
	return chosen

func _seconds(otherwise: float) -> float:
	return OS.get_environment("SECONDS").to_float() if OS.has_environment("SECONDS") else otherwise

# -------------------------------------------------------------------- live ---

func _live(t: TestRunner, city_seed: int, day: int) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE,
			["--seed", str(city_seed), "--day", str(day), "--invincible"], null, false, MapCache.source())
	var main := booted.main
	await Boot.press_title_button(t, main)
	await Boot.wait_out_her_door(t, main)
	var map := Boot.city(main).map()
	var crowd: Crowd = Boot.city(main).find_children("*", "Crowd", true, false)[0]
	var her := Boot.player(main)
	var way := _to_the_farthest_calm_and_back(map, map.world_to_tile(map.doorstep_world_position()))
	var frozen := Frozen.new()
	var seen := {"at": 0, "version": map.obstruction_version(), "changes": 0, "least": 100000, "most": 0, "ticks": 0}
	await PhysicsTicks.pass_ticks_faster(t, ceili(_seconds(90.0) / STEP), FASTER, func(_ran: int) -> bool:
			if not Boot.day(main).is_running() or int(seen.at) >= way.size():
				return true
			if her.global_position.distance_to(way[seen.at]) < 8.0:
				seen.at = int(seen.at) + 1
			if int(seen.at) < way.size():
				her.lead(her.global_position.direction_to(way[seen.at]), Tuning.WALK_SPEED)
			seen.changes = int(seen.changes) + int(map.obstruction_version() != seen.version)
			seen.version = map.obstruction_version()
			seen.least = mini(int(seen.least), crowd.agent_count())
			seen.most = maxi(int(seen.most), crowd.agent_count())
			seen.ticks = int(seen.ticks) + 1
			frozen.look(crowd)
			return false)
	her.release()
	print("LIVE seed %d day %d: %.0f s, a body changed on %d ticks, agents %d to %d, %s"
			% [city_seed, day, int(seen.ticks) * STEP, seen.changes, seen.least, seen.most, frozen.said()])
	booted.free_all()
	seat.end()

func _to_the_farthest_calm_and_back(map: CityMap, from: Vector2i) -> PackedVector2Array:
	var field := map.walk_field(from)
	var width := map.size_in_tiles().x
	var farthest := from
	for block in map.calm_blocks_now():
		var tile := map.world_to_tile(map.tile_rect_to_world(ClosurePlanner.calm_area_rect(map, block)).get_center())
		if map.reaches(field, tile) and field[tile.y * width + tile.x] > field[farthest.y * width + farthest.x]:
			farthest = tile
	var back := PackedVector2Array()
	var at := farthest
	while at != from:
		back.append(map.tile_to_world(at))
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if map.reaches(field, at + step) and field[(at.y + step.y) * width + at.x + step.x] == field[at.y * width + at.x] - 1:
				at += step
				break
	var way := back.duplicate()
	way.reverse()
	way.append_array(back)
	return way

# -------------------------------------------------------------------- door ---

func _door(t: TestRunner, city_seed: int, wait: int) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(city_seed), "--invincible"], null, false,
			MapCache.source())
	var main := booted.main
	await PhysicsTicks.pass_ticks(t, wait)
	await Boot.press_title(t, main, "Tap", true)
	await PhysicsTicks.pass_ticks_faster(t, 60 * 30, FASTER, func(_ran: int) -> bool:
			return main.find_children("*", "OpeningShot", false, false).is_empty())
	var her := Boot.player(main)
	var crowd: Crowd = Boot.city(main).find_children("*", "Crowd", true, false)[0]
	var stood := her.global_position
	var frozen := Frozen.new()
	var seen := {"moved": 0.0, "first": -1, "ticks": 0}
	await PhysicsTicks.pass_ticks_faster(t, ceili(_seconds(30.0) / STEP), FASTER, func(_ran: int) -> bool:
			if not Boot.day(main).is_running():
				return true
			var off := her.global_position.distance_to(stood)
			if off > 0.01 and int(seen.first) < 0:
				seen.first = seen.ticks
			seen.moved = maxf(float(seen.moved), off)
			seen.ticks = int(seen.ticks) + 1
			frozen.look(crowd, stood)
			return false)
	print("DOOR seed %d wait %d: stood %.0f s at %s, moved by %.2f px (tick %d), %s"
			% [city_seed, wait, int(seen.ticks) * STEP, stood, seen.moved, seen.first, frozen.said()])
	booted.free_all()
	seat.end()

# -------------------------------------------------------------------- cost ---

func _cost(t: TestRunner) -> void:
	for city_seed in _chosen("SEEDS", [4242, 7]):
		var map := MapCache.of(city_seed)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(city_seed), map)
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		var closures := RandomNumberGenerator.new()
		closures.seed = city_seed
		city.start_day(state, 1, closures)
		var events := RandomNumberGenerator.new()
		events.seed = city_seed
		var consumed: Array[String] = []
		RunCity.events(city).start_day(DaySpec.for_day(1), events, consumed)
		var crowd := RunCity.crowd(city)
		var rng := RandomNumberGenerator.new()
		rng.seed = city_seed
		var at := map.doorstep_world_position()
		crowd.start_day(1, rng, at)
		var body := map.doorstep_tiles()
		var with := PackedFloat32Array()
		var without := PackedFloat32Array()
		for tick in 3600:
			var changes := tick % 10 == 0
			if changes and tick % 20 == 0:
				map.obstruct_tiles(1, body)
			elif changes:
				map.release_obstruction(1)
			var began := Time.get_ticks_usec()
			crowd.step(STEP)
			(with if changes else without).append((Time.get_ticks_usec() - began) / 1000.0)
		with.sort()
		without.sort()
		print("COST seed %d, %d agents: a body changed %.2f ms (95 of 100 under %.2f), none changed %.2f (%.2f)" % [city_seed,
				crowd.agent_count(), with[with.size() / 2], with[floori(with.size() * 0.95)], without[without.size() / 2],
				without[floori(without.size() * 0.95)]])
		crowd.clear()
		city.free()
