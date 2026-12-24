extends RefCounted
## Measurement probe for merry-owl: how many cyclists she meets on a day's walk, with every body of the day on the
## map. Not a suite: it prints rather than asserting, so it lives under `tests/probes/` and runs only by name:
##
##     MERRY_OWL_FROM=0 MERRY_OWL_DAYS=6 tools/test.sh probes/merry_owl_cyclists_met.gd    (prints MET lines)
##
## **Nothing is forced**: generated cities as the game stands them (`RunCity.build()`, the day started by the
## events' manager), the manager's own tick, the director's own bag and clock. City-day `i` is day 2 to 14 in turn
## (`2 + i % 13`), a city of its own each. She walks the main road's sidewalk from the middle of the map for the whole
## day at her walking pace, north first and turning round at the map's edges, and steps to the nearest open tile beside
## her line past what stands on it, as a player would.
##
## **What she sees moves with her** (`FakeViewFocus`): the camera's centre as far the way she walks as her camera
## leads her at the longest (`Stroller.longest_lead_for()`), with the margin a walking camera's drawing can stand off
## it. Her own camera answers nothing here, since the walk moves her by hand.
##
## **What is counted**, of every cyclist's badge: whether it was withdrawn, whether the cyclist it brought came level
## with her (`reached`), and of those how many did on her own side of the road (`on her side`: no road between his line
## and hers). Each who did not prints the columns of the street he, she and her line are in (`MET OFF`).

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 20.0
const EDGE := 200.0

func run(t: TestRunner) -> void:
	var from := int(OS.get_environment("MERRY_OWL_FROM"))
	var days := maxi(1, int(OS.get_environment("MERRY_OWL_DAYS")))
	var total := {}
	for i in range(from, from + days):
		var counts := _one_day(t, absi(hash("merry-owl:met:%d" % i)), 2 + i % (Tuning.RUN_LENGTH_DAYS - 1))
		print("MET %d day %d: %s" % [i, 2 + i % (Tuning.RUN_LENGTH_DAYS - 1), counts])
		for key: String in counts:
			total[key] = int(total.get(key, 0)) + int(counts[key])
	print("MET TOTAL from %d, %d city-days: %s" % [from, days, total])
	t.check(true, "printed")

func _one_day(t: TestRunner, city_seed: int, day: int) -> Dictionary:
	var run_state := RunCity.started_run(city_seed)
	run_state.header().set_day(day)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run_state, CityGenerator.generate(city_seed, Lattices.game()), RunCity.new_builder())
	var events := RunCity.events(city)
	events.set_physics_process(false)
	events.stream_within(Tuning.EVENT_STREAM_RADIUS)
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	events.use_player(her)
	var spec := DaySpec.for_day(day)
	RigStreets.begin(city.streets(), city.map(), spec)
	var rng := RandomNumberGenerator.new()
	rng.seed = city_seed
	var consumed: Array[String] = []
	var start := CrowdLanes.arterial_pavement(city.map())
	start.y = city.map().world_size().y * 0.5
	her.global_position = start
	events.start_day(spec, rng, consumed, start)
	var counts := {"badges": 0, "withdrawn": 0, "came": 0, "reached": 0, "on her side": 0}
	_walk(events, her, start, Tuning.day_length(day), counts)
	her.free()
	city.free()
	return counts

func _walk(events: EventManager, her: Stroller, start: Vector2, seconds: float, counts: Dictionary) -> void:
	var map := events.world.city_map()
	var way := Vector2.UP
	var focus := FakeViewFocus.new()
	var margin := VisibleView.margin_after(Tuning.WALK_SPEED / Engine.physics_ticks_per_second)
	events.use_view_focus(focus)
	var up: Array[PendingWarning] = []
	var coming := {}
	var warned_on := -1
	for _tick in int(seconds / STEP):
		if her.global_position.y < EDGE:
			way = Vector2.DOWN
		elif her.global_position.y > map.world_size().y - EDGE:
			way = Vector2.UP
		her.velocity = way * Tuning.WALK_SPEED
		her.global_position = _open_beside(map, Vector2(start.x, her.global_position.y + way.y * Tuning.WALK_SPEED * STEP))
		focus.move_to(her.global_position + Stroller.longest_lead_for(way), margin)
		var before := {}
		for instance in events.instances():
			before[instance.get_instance_id()] = true
		events._physics_process(STEP)
		for warning in events.pending_warnings():
			if warning.row().id() == "cyclist" and not up.has(warning):
				up.append(warning)
				counts["badges"] += 1
				warned_on = _offset(map, her.global_position)
		for warning: PendingWarning in up.duplicate():
			if not events.pending_warnings().has(warning):
				up.erase(warning)
				counts["withdrawn" if warning.was_withdrawn() else "came"] += 1
		for instance in events.instances():
			if instance.row_id() != "cyclist":
				continue
			var id := instance.get_instance_id()
			var ahead := signf(instance.global_position.y - her.global_position.y)
			if not before.has(id):
				coming[id] = ahead
			elif coming.has(id) and ahead != coming[id]:
				coming.erase(id)
				counts["reached"] += 1
				var is_beside := _no_road_between(map, instance.global_position, her.global_position)
				counts["on her side"] += int(is_beside)
				if not is_beside:
					print("MET OFF: her line %d, she was on %d as his badge went up and is on %d, he is on %d" % [
							_offset(map, start), warned_on, _offset(map, her.global_position),
							_offset(map, instance.global_position)])

## Which column of the street running up the screen `at` is in, from its left, or -1 for none.
static func _offset(map: CityMap, at: Vector2) -> int:
	return map.lattice().streets(true).offset_at(map.world_to_tile(at).x)

## `at`, or the nearest place level with it that is open to her where that one is not, or `at` where none within a
## street's width is.
static func _open_beside(map: CityMap, at: Vector2) -> Vector2:
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	for off in range(0, 200, 8):
		for side: float in [1.0, -1.0]:
			var there := at + Vector2(side * off, 0.0)
			if map.in_bounds(map.world_to_tile(there)) and map.passable(map.world_to_tile(there), walks):
				return there
	return at

## Whether the street running up the screen that both stand in has no road between their two columns.
static func _no_road_between(map: CityMap, one: Vector2, other: Vector2) -> bool:
	var street := map.lattice().streets(true)
	var low := map.world_to_tile(Vector2(minf(one.x, other.x), one.y)).x
	var high := map.world_to_tile(Vector2(maxf(one.x, other.x), one.y)).x
	for column in range(low, high + 1):
		if street.is_road(street.offset_at(column)):
			return false
	return true
