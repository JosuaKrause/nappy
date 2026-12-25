extends RefCounted
## What the crowd's tick costs at a busy corner, part by part, and whether two trees move everybody the same way
## (merry-walrus). Not a suite: it prints.
##
## For each city of `SEEDS` on each day of `DAYS`, with the day's events standing, she goes round three corners in turn for
## `SECONDS` (60) each, over every crosswalk of it and with a stand between two, the crowd's box round her: one of the main
## road (`main`), and two of junctions no light decides (`side`, `far`). `DARK=1` takes the power away. `ONLY=main` has one corner.
##
## A `TICK` line a corner: the middle of the ticks, and the ones only 5 and 1 in a hundred are slower than, in ms, of the
## whole and of each part of `PARTS`, and the machine's load. A `PLACES` line a corner: a digest of where everybody is and how fast
## they are, over every tick so far, each `EVERY` ticks. **Two trees that print the same digests move everybody the same.**
##
## It names what only one of the trees may have as text, so that the same file runs on an older one. Run the trees in turn, one
## at a time: the machine's load moves the figures by more than a change does.
##
##     SEEDS=4242 DAYS=1 tools/test.sh probes/merry_walrus_crowd_tick.gd

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const EVERY := 300
## The first seconds are not timed: the morning's crowd finds its places.
const WARMUP := 150
const STANDS_FOR := 60
## In the order of the tick: what is refreshed at its start; the queue and its separation; the cars asked of her and of who is on
## the road; the junctions; gates and huts; her own half; the steps of the walkers and of the cars.
const PARTS: Array[String] = ["refresh", "queue", "her", "people", "junctions", "doors", "meets", "walkers", "cars"]

func run(t: TestRunner) -> void:
	var seconds := OS.get_environment("SECONDS").to_float() if OS.has_environment("SECONDS") else 60.0
	for city_seed in _chosen("SEEDS", [4242, 90210]):
		# As in the game, only who is on the screen is drawn.
		var builder := RunCity.new_builder()
		var drawn := DrawnView.on(t)
		builder.use_the_drawn_view(drawn)
		builder.use_the_crowds_screen(ScreenCrowdView.new(t, drawn), CrowdTiming.new())
		var map := CityGenerator.generate(city_seed, Lattices.game())
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(city_seed), map, builder)
		for day in _chosen("DAYS", [1]):
			_begin(city, map, city_seed, day)
			city.traffic_signals().use_power(not OS.has_environment("DARK"))
			var corners := _corners(map)
			for which: String in corners:
				if not OS.has_environment("ONLY") or which in OS.get_environment("ONLY").split(","):
					_go_round(city, map, city_seed, day, which, corners[which], ceili(seconds / STEP))
		city.free()
	t.check(true, "measured")

func _chosen(named: String, otherwise: Array[int]) -> Array[int]:
	if not OS.has_environment(named):
		return otherwise
	var chosen: Array[int] = []
	for one in OS.get_environment(named).split(","):
		chosen.append(one.to_int())
	return chosen

func _begin(city: City, map: CityMap, city_seed: int, day: int) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var closures := RandomNumberGenerator.new()
	closures.seed = hash("closures:%d:%d" % [city_seed, day])
	city.start_day(state, day, closures)
	var events := RandomNumberGenerator.new()
	events.seed = hash("events:%d:%d" % [city_seed, day])
	var consumed: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(day), events, consumed)

## A corner of the main road and two crossroads off it.
func _corners(map: CityMap) -> Dictionary[String, Vector2i]:
	var main := map.main_road_corridor()
	var corners: Dictionary[String, Vector2i] = {"main": Vector2i(main, 5)}
	for at: Vector2i in [Vector2i(main - 1, 5), Vector2i(main - 1, 6), Vector2i(main - 2, 5), Vector2i(main - 2, 4), Vector2i(main - 1, 4),
			Vector2i(main + 1, 5), Vector2i(main + 1, 7), Vector2i(main + 2, 6), Vector2i(main + 2, 4), Vector2i(main + 1, 3)]:
		if not _is_a_crossroads(map, at):
			continue
		if not corners.has("side"):
			corners["side"] = at
		elif not corners.has("far") and absi(at.x - corners["side"].x) + absi(at.y - corners["side"].y) > 1:
			corners["far"] = at
	return corners

## Whether all four of its crosswalks are painted.
func _is_a_crossroads(map: CityMap, at: Vector2i) -> bool:
	var box := map.lattice().box_rect(at)
	var painted := 0
	for x in range(box.position.x, box.end.x):
		painted += int(map.is_crossing(Vector2i(x, box.position.y))) + int(map.is_crossing(Vector2i(x, box.end.y - 1)))
	for y in range(box.position.y, box.end.y):
		painted += int(map.is_crossing(Vector2i(box.position.x, y))) + int(map.is_crossing(Vector2i(box.end.x - 1, y)))
	return painted >= 8

func _go_round(city: City, map: CityMap, city_seed: int, day: int, which: String, at: Vector2i, ticks: int) -> void:
	var crowd := RunCity.crowd(city)
	var box := map.grid().rect_of(map.lattice().box_rect(at)).grow(-20.0)
	var her := Stroller.new()
	her.set_physics_process(false)
	her.set_process(false)
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	her.position = box.position
	city.add_child(her)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [city_seed, day, which])
	crowd.start_day(day, rng, her.position)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd.use_focus(StrollerFocus.new(her))
	crowd.use_player(her)
	var goes_to: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	var next := 1
	var stands := STANDS_FOR
	var took: Array[PackedFloat32Array] = []
	for part in PARTS.size() + 1:
		took.append(PackedFloat32Array())
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	var digests: Array[String] = []
	var load_before := _load()
	for tick in ticks:
		her.velocity = Vector2.ZERO
		if stands > 0:
			stands -= 1
		else:
			her.velocity = her.global_position.direction_to(goes_to[next]) * Tuning.WALK_SPEED
			her.global_position = her.global_position.move_toward(goes_to[next], Tuning.WALK_SPEED * STEP)
			if her.global_position == goes_to[next]:
				next = (next + 1) % goes_to.size()
				stands = STANDS_FOR
		var parts := _tick(crowd)
		if tick >= WARMUP:
			for part in parts.size():
				took[part].append(parts[part] / 1000.0)
		var places := PackedFloat32Array()
		for agent in crowd.agents():
			places.append_array([agent.position.x, agent.position.y, agent.speed()])
		digest.update(places.to_byte_array())
		if (tick + 1) % EVERY == 0:
			digests.append(digest.finish().hex_encode().left(10))
			digest.start(HashingContext.HASH_SHA256)
			digest.update(digests[-1].to_utf8_buffer())
	var said: Array[String] = []
	for part in took.size():
		var sorted := took[part]
		sorted.sort()
		said.append("%s %.2f %.2f %.2f" % ["whole" if part == PARTS.size() else PARTS[part], _at(sorted, 0.5), _at(sorted, 0.95), _at(sorted, 0.99)])
	print("TICK %d day %d %s, %d agents, load %s to %s: %s" % [city_seed, day, which, crowd.agent_count(), load_before, _load(), " | ".join(said)])
	print("PLACES %d day %d %s: %s" % [city_seed, day, which, " ".join(digests)])
	crowd.clear()
	her.free()

func _at(sorted: PackedFloat32Array, share: float) -> float:
	return sorted[floori(sorted.size() * share)]

func _load() -> String:
	var read := FileAccess.open("/proc/loadavg", FileAccess.READ)
	return read.get_line().get_slice(" ", 0) if read != null else "?"

## The live tick (`Crowd._tick_the_crowd()`), call by call: how long each of `PARTS` took, and the whole, in microseconds.
func _tick(crowd: Crowd) -> PackedFloat32Array:
	var marks := PackedInt64Array([Time.get_ticks_usec()])
	crowd._map.course_keepers().gather()
	crowd._signals.advance(STEP)
	for named: String in ["_curbs", "_gap"]:
		var part: RefCounted = crowd.get(named)
		if part != null:
			part.call("refresh")
	crowd._pockets.refresh(crowd._map)
	crowd._ground.refresh(crowd._map)
	crowd._tick_the_car_free_start(STEP)
	marks.append(Time.get_ticks_usec())
	var lanes := crowd._resolve_the_queues()
	crowd._keep_room_for_the_turning(lanes)
	crowd._index_the_queues(lanes)
	crowd._book_the_turns()
	marks.append(Time.get_ticks_usec())
	crowd._tell_the_cars_of_her(STEP)
	marks.append(Time.get_ticks_usec())
	if crowd.has_method("_tell_the_cars_of_the_people"):
		crowd.call("_tell_the_cars_of_the_people")
	marks.append(Time.get_ticks_usec())
	crowd._give_way_at_junctions()
	marks.append(Time.get_ticks_usec())
	crowd._stop_for_gates(STEP)
	crowd._hold_walkers_at_doors(STEP)
	marks.append(Time.get_ticks_usec())
	crowd._follow_the_focus()
	crowd._meet_the_player()
	marks.append(Time.get_ticks_usec())
	# The crowd holds its walkers first and its cars after them, but for the few that come in later.
	var steps_cars := 0
	var began := marks[-1]
	var is_car := false
	for agent in crowd._agents:
		if agent.is_car() != is_car:
			var now := Time.get_ticks_usec()
			if is_car:
				steps_cars += now - began
			began = now
			is_car = not is_car
		agent.step(STEP)
	var ended := Time.get_ticks_usec()
	if is_car:
		steps_cars += ended - began
	var parts := PackedFloat32Array()
	for i in range(1, marks.size()):
		parts.append(marks[i] - marks[i - 1])
	parts.append(ended - marks[-1] - steps_cars)
	parts.append(steps_cars)
	parts.append(ended - marks[0])
	return parts
