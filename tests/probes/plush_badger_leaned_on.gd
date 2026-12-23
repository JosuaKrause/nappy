extends "res://tests/crowd_street_rig.gd"
## **What whoever walks does while she leans on him**: how far off his way he goes, whether he ever jumps or stands
## on the road, and whether he still comes to where he was going. Not a suite, it prints rather than asserts:
##
##     tools/test.sh probes/plush_badger_leaned_on.gd > out.txt
##     grep -E '^(LEAN|KEYS|CROWD|TALKED|TAKER) ' out.txt
##
## Each row of `ROWS` walks the neighbor's way to the station in each of `SEEDS` generated cities, on day 1 and with
## no crowd; the man who shouts paces its first stretch. `LEAN` is with a stand-in for her that keeps walking at his
## middle at her pace, however she is pushed: `nobody` (she is far off), `five` (from his second second to his
## seventh) and `all` (all the way), from behind him and from his side. `KEYS` is the real stroller in the first
## `KEYS_SEEDS` of the cities, the keys held toward him for five seconds.
##
## `CROWD` is the measure, a walker of the crowd leaned on the same way with the keys: `CROWD seconds bumps off jump`.
##
## `TALKED` is the talking mother, leaned on the same ways for `TALKED_FOR` seconds from the end of her talk as she
## leaves, and `TAKER` the unmarked van's man, out of a real van beside three walkers of the crowd, leaned on from
## when he gets out. Neither has a way laid for him, so `off` is how far he was from the ground the `nobody` run of
## the same city covered, and `jump` for the taker the most he moved in one tick beyond the most he did alone.
##
## `LEAN seed row how end seconds bumps off jump road back`: how he ended (`door`, `leaves`, `walks` for one still
## at it), when, the bumps, the furthest he was off his way, the most he moved in one tick beyond his own step, the
## ticks he stood on the carriageway beside a way that was not on it, and the seconds from her last touch until he
## was back on his way (`-` for never off it).

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const CrowdStreetRig := preload("res://tests/crowd_street_rig.gd")
const MapCache := preload("res://tests/city_map_cache.gd")
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const SEEDS := 5
const KEYS_SEEDS := 2
const ROWS: Array[String] = ["neighbor", "dog_walker", "homeless_yeller", "schoolchildren", "street_chase"]
## The game's own tick.
const STEP := 1.0 / 30.0
const PACED := 320.0
const LONGEST := 150.0
const PACES_FOR := 40.0
const HOWS: Array[String] = ["nobody", "five behind", "five side", "all behind", "all side"]
const TALKED_FOR := 20.0

var _bumps := 0
## Where the talking mother was, tick by tick, with nobody near.
var _alone: Array[Vector2] = []

func run(t: TestRunner) -> void:
	var bumped := func(_at: Vector2) -> void: _bumps += 1
	EventBus.crowd_bumped.connect(bumped)
	for seed_value in range(1, SEEDS + 1):
		var run_state := RunCity.started_run(2)
		var library := AtlasLibrary.new()
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var builder := RunCity.new_builder()
		var drawn := DrawnView.on(t)
		builder.use_the_drawn_view(drawn)
		builder.use_the_crowds_screen(ScreenCrowdView.new(t, drawn), CrowdTiming.new())
		RunCity.build(city, run_state, CityGenerator.generate(seed_value, Lattices.game()), builder, false, library)
		var events := RunCity.events(city)
		events.use_bus(EventBus)
		_begin_the_day(city, run_state, seed_value)
		var station := StationWay.new(city.map(), EventInstance.mover_for(Shipped.rows().by_id("neighbor")))
		var way := station.lay_the_way(city.map().doorstep_world_position() + Vector2(48.0, 0.0))
		for how in HOWS:
			Walk.new(self, seed_value, city, events, "chatting_mother", how, way).walk(t)
		for id in ROWS:
			for how in HOWS:
				Walk.new(self, seed_value, city, events, id, how, way).walk(t)
			if seed_value <= KEYS_SEEDS:
				await Walk.new(self, seed_value, city, events, id, "five keys", way).press_the_keys(t)
		city.free()
		if seed_value <= KEYS_SEEDS:
			await _a_walker_of_the_crowd(t, seed_value)
	EventBus.crowd_bumped.disconnect(bumped)
	_the_vans_man(t)
	t.check(true, "printed")

## The unmarked van on a straight run of street, as `tests/test_van_takes_a_passer_by.gd` sets it up, and its man
## leaned on by a stand-in for her from when he gets out.
func _the_vans_man(t: TestRunner) -> void:
	var seed_value := 4242
	var map := MapCache.of(seed_value)
	var run_of := a_straight_run(map, 24)
	var street := Vector2i(-1, -1)
	for along in range(run_of.y + 1, run_of.y + 24 - Lattices.across().block()):
		var clear := Lattices.across().offset_at(along - 1) >= 0
		for tile in range(along, along + Lattices.across().block()):
			clear = clear and Lattices.across().offset_at(tile) < 0
		if clear and street.x < 0:
			street = Vector2i(run_of.x, along)
	var alone := PackedVector2Array()
	var alone_step := 0.0
	for how in HOWS:
		var crowd := a_crowd(t, map)
		var up := float(street.y) * Tuning.TILE_SIZE + 28.0
		var lane := CrowdLanes.road_lane(Lattices.up(), 1.0)
		var road_x := CrowdLanes.lane_centre(Lattices.up(), street.x, lane)
		var sidewalk_x := CrowdLanes.walker_lane_centre(Lattices.up(), street.x, 0, Lattices.up().sidewalk_lanes())
		for spot: float in [25.0, 50.0, 85.0]:
			place_on(crowd, map, CrowdAgent.Kind.WALKER, street.x, 0, up + 145.0 + spot, -1.0)
		var where := WhereSheIs.nowhere()
		var lines: Array[String] = []
		var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(where) \
				.in_the_city(map).tracing_to(RecordingTrace.new(lines))
		surroundings.passers_by().use(crowd.walker_near, crowd.walker_still_near, crowd.give_up_the_walker_at)
		var van_row := Shipped.rows().by_id("abduction")
		var man_row := Shipped.rows().man_out_of(van_row, DaySpec.for_day(10))
		var her := Vector2(sidewalk_x, up + 145.0)
		var view := VisibleView.new()
		view.look(Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
		var path := PackedVector2Array([Vector2(road_x, up - 260.0), Vector2(road_x, up + 400.0)])
		var van := EventInstance.new()
		van.setup(van_row, path[0], path, Vector2.DOWN, surroundings)
		t.add_child(van)
		van.set_process(false)
		crowd.use_focus(FakeCrowdFocus.new(her))
		var man: EventInstance = null
		var at := her
		var was := Vector2.INF
		var heads := Vector2.DOWN
		var out_for := 0.0
		var bumps := 0
		var in_contact := false
		var held := false
		var off := 0.0
		var step_most := 0.0
		var road := 0
		for i in int(round(40.0 / STEP)):
			where.tell(her, Vector2.INF, view)
			van.step(STEP)
			van.lets_out_as(man_row)
			if man == null and van.officers_owed() > 0:
				man = EventInstance.new()
				man.setup(man_row, van.where_its_officer_may_get_out(man_row, 0, 1)[0], PackedVector2Array(),
						(her - van.global_position).normalized(), surroundings)
				van.let_out(man)
			if man != null:
				man.step(STEP)
				out_for += STEP
				var here := man.global_position
				held = held or man.is_holding_someone()
				var leans := how.begins_with("all") or how.begins_with("five") and out_for < 5.0
				if leans:
					var beside := here + (-heads if how.ends_with("behind") else heads.orthogonal()) * 10.0
					if at.distance_to(here) > 60.0:
						at = beside
					at = at.move_toward(here, Tuning.WALK_SPEED * STEP)
					var push := man.meet_her(at)
					if push != Vector2.ZERO and not in_contact:
						bumps += 1
					in_contact = push != Vector2.ZERO
				here = man.global_position
				if was != Vector2.INF and man.visible:
					if here.distance_to(was) > 0.01:
						heads = was.direction_to(here)
					step_most = maxf(step_most, here.distance_to(was))
				was = here
				if how == "nobody":
					alone.append(here)
				else:
					var on_it := alone[0]
					for point in alone:
						if point.distance_squared_to(here) < on_it.distance_squared_to(here):
							on_it = point
					off = maxf(off, here.distance_to(on_it))
					if map.is_carriageway(map.world_to_tile(here)) and not map.is_carriageway(map.world_to_tile(on_it)):
						road += 1
			crowd.step(STEP)
			if man != null and man.is_gone():
				break
		if how == "nobody":
			alone_step = step_most
		print("TAKER %d %s end=%s t=%.1f held=%s bumps=%d off=%.1f jump=%.1f road=%d" % [seed_value,
				how.replace(" ", "_"), "door" if man != null and man.is_gone() else "walks", out_for,
				"yes" if held else "no", bumps, off, maxf(0.0, step_most - alone_step), road])
		van.free()
		if man != null:
			man.free()
		free_crowd(crowd)

func _a_walker_of_the_crowd(t: TestRunner, seed_value: int) -> void:
	var map := CityGenerator.generate(seed_value, Lattices.game())
	var rig := CrowdStreetRig.new()
	var crowd := rig.a_crowd(t, map)
	var run_of := rig.a_straight_run(map, 24)
	crowd.use_bus(EventBus)
	for speed: float in [Tuning.PEDESTRIAN_SPEED.x, Tuning.PEDESTRIAN_SPEED.y]:
		var him := rig.place_on(crowd, map, CrowdAgent.Kind.WALKER, run_of.x, 0,
				run_of.y * Tuning.TILE_SIZE, 1.0, true, [], speed)
		him.hide()
		var her: Stroller = STROLLER_SCENE.instantiate()
		t.add_child(her)
		her.global_position = him.global_position + Vector2(8.0, 60.0)
		crowd.use_player(her)
		crowd.use_focus(StrollerFocus.new(her))
		var before := _bumps
		var lane := him.global_position.x
		var found := [0.0, 0.0, him.global_position]
		await PhysicsTicks.pass_ticks(t, PhysicsTicks.ticks_for(5.0), func(_tick: Variant) -> void:
			var at := him.global_position
			found[0] = maxf(found[0], absf(at.x - lane))
			found[1] = maxf(found[1], at.distance_to(found[2]) - speed * STEP)
			found[2] = at
			Walk.hold_the_keys(at - her.global_position))
		Walk.hold_the_keys(Vector2.ZERO)
		print("CROWD 5.0 %d %.1f %.1f" % [_bumps - before, found[0], found[1]])
		crowd.use_player(null)
		crowd.use_focus(null)
		her.free()
	rig.free_crowd(crowd)

func bumps() -> int:
	return _bumps

func _begin_the_day(city: City, run_state: RunState, seed_value: int) -> void:
	run_state.header().set_day(1)
	var state := run_state.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(city.map().plans_by_block(), 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	city.start_day(state, 1, rng)
	RunCity.events(city).start_day(DaySpec.for_day(1), rng, [], city.map().doorstep_world_position())

class Walk:
	var _probe: RefCounted
	var _seed: int
	var _city: City
	var _events: EventManager
	var _id: String
	var _how: String
	var _way: PackedVector2Array
	var _him: EventInstance
	var _her: Stroller
	var _clock := 0.0
	var _bumps_before := 0
	var _was := Vector2.INF
	var _heads := Vector2.RIGHT
	var _off := 0.0
	var _jump := 0.0
	var _road := 0
	var _touched_at := -1.0
	var _back_after := -1.0
	var _end := "walks"

	func _init(probe: RefCounted, seed_value: int, city: City, events: EventManager, id: String, how: String,
			way: PackedVector2Array) -> void:
		_probe = probe
		_seed = seed_value
		_city = city
		_events = events
		_id = id
		_how = how
		_way = way.duplicate()
		if id == "chatting_mother" and how == "nobody":
			(probe.get("_alone") as Array).clear()
		if id == "homeless_yeller":
			_way = _first_stretch(way)

	func _first_stretch(way: PackedVector2Array) -> PackedVector2Array:
		var stretch := PackedVector2Array([way[0]])
		var left := PACED
		for i in range(1, way.size()):
			var leg := way[i - 1].distance_to(way[i])
			stretch.append(way[i - 1].move_toward(way[i], left))
			left -= leg
			if left <= 0.0:
				break
		return stretch

	func _begin(t: TestRunner, driven: bool) -> void:
		_her = STROLLER_SCENE.instantiate()
		t.add_child(_her)
		_her.set_physics_process(driven)
		_her.global_position = _way[0] + Vector2(30.0, 60.0) if driven else _way[0] + Vector2(-400.0, 0.0)
		_events.use_player(_her)
		var row := Shipped.rows().by_id(_id)
		_him = _events.spawn_extra(row, _way[0], _way)
		if _id == "neighbor":
			_him.go_in_at(StationWay.new(_city.map(), EventInstance.mover_for(row)), _events.door_holds())
		if _id == "chatting_mother":
			_him.start_chat()
			for i in int(ceil((row.detains_for() + 0.1) / STEP)):
				_events.visible_view().look(Rect2(_him.global_position - Tuning.VIEW_HALF_EXTENT,
						Tuning.VIEW_HALF_EXTENT * 2.0), null)
				_events._tick_the_events(STEP)
		_bumps_before = _probe.call("bumps")

	## The stand-in: she walks at him, or keeps out of his way but near enough that he stays in the world.
	func walk(t: TestRunner) -> void:
		_begin(t, false)
		var longest := PACES_FOR if _id == "homeless_yeller" else TALKED_FOR if _id == "chatting_mother" else LONGEST
		while _clock < longest and _goes_on():
			var at := _him.global_position
			var leans := _how.begins_with("all") and _clock > 2.0 or _how.begins_with("five") and _clock > 2.0 and _clock < 7.0
			if leans:
				var beside := at + (-_heads if _how.ends_with("behind") else _heads.orthogonal()) * 10.0
				if _her.global_position.distance_to(at) > 60.0:
					_her.global_position = beside
				_her.global_position = _her.global_position.move_toward(at, Tuning.WALK_SPEED * STEP)
			else:
				_her.global_position = at + Vector2(0.0, 200.0)
			_events.visible_view().look(Rect2(_her.global_position - Tuning.VIEW_HALF_EXTENT,
					Tuning.VIEW_HALF_EXTENT * 2.0), null)
			_events._tick_the_events(STEP)
			_clock += STEP
			_look()
			if _id == "chatting_mother" and _how == "nobody" and _goes_on():
				(_probe.get("_alone") as Array).append(_him.global_position)
		_say("TALKED" if _id == "chatting_mother" else "LEAN")

	## The real stroller, the keys nearest the way to him held for five seconds on the engine's own ticks.
	func press_the_keys(t: TestRunner) -> void:
		_begin(t, true)
		await PhysicsTicks.pass_ticks(t, PhysicsTicks.ticks_for(12.0), func(_tick: Variant) -> bool:
			_clock += STEP
			hold_the_keys(_him.global_position - _her.global_position if _goes_on() and _clock < 7.0 else Vector2.ZERO)
			if _goes_on():
				_look()
			return not _goes_on())
		hold_the_keys(Vector2.ZERO)
		_say("KEYS")

	static func hold_the_keys(toward: Vector2) -> void:
		var most := maxf(absf(toward.x), absf(toward.y))
		var held := {"move_right": toward.x, "move_left": -toward.x, "move_down": toward.y, "move_up": -toward.y}
		for key: String in held:
			if most > 0.0 and float(held[key]) > most * 0.4:
				Input.action_press(key)
			else:
				Input.action_release(key)

	func _goes_on() -> bool:
		if not is_instance_valid(_him) or _him.is_gone():
			_end = "door"
			return false
		if _him.is_on_its_way_out() and _id != "chatting_mother":
			_end = "leaves"
			return false
		return true

	func _look() -> void:
		if not is_instance_valid(_him) or not _him.visible or _him.is_gone() \
				or (_him.is_on_its_way_out() and _id != "chatting_mother"):
			_was = Vector2.INF
			return
		var at := _him.global_position
		var on_it := _nearest_on_his_way(at)
		var off := at.distance_to(on_it)
		if _was != Vector2.INF:
			if at.distance_to(_was) > 0.01:
				_heads = _was.direction_to(at)
			_jump = maxf(_jump, at.distance_to(_was) - _him.row().speed() * STEP)
		_was = at
		_off = maxf(_off, off)
		if _on_the_road(at) and not _on_the_road(on_it):
			_road += 1
		if at.distance_to(_her.global_position) < Tuning.BUMP_CLEAR_RADIUS:
			_touched_at = _clock
			_back_after = -1.0
		elif _touched_at >= 0.0 and _back_after < 0.0 and off < 0.5:
			_back_after = _clock - _touched_at

	func _on_the_road(at: Vector2) -> bool:
		var tile := _city.map().world_to_tile(at)
		return _city.map().is_carriageway(tile) and not _city.map().is_crossing(tile)

	func _nearest_on_his_way(at: Vector2) -> Vector2:
		# The talking mother leaves by a way of her own: the ground she covered with nobody near.
		var way := _way
		if _id == "chatting_mother":
			way = PackedVector2Array(_probe.get("_alone") as Array)
		if way.size() < 2:
			return at
		var nearest := way[0]
		for i in range(1, way.size()):
			var on_leg := Geometry2D.get_closest_point_to_segment(at, way[i - 1], way[i])
			if on_leg.distance_to(at) < nearest.distance_to(at):
				nearest = on_leg
		return nearest

	func _say(what: String) -> void:
		print("%s %d %s %s end=%s t=%.0f bumps=%d off=%.1f jump=%.1f road=%d back=%s" % [what, _seed,
				_id, _how.replace(" ", "_"), _end, _clock, int(_probe.call("bumps")) - _bumps_before, _off, _jump, _road,
				"%.1f" % _back_after if _back_after >= 0.0 else "-"])
		if is_instance_valid(_him) and not _him.is_gone():
			_events.retire(_him)
		_events.use_player(null)
		_her.free()
