extends RefCounted
## Measurement probe for merry-owl, a cyclist's badge goes up only for a cyclist who can come. Not a
## suite: it prints rather than asserting, so it lives under `tests/probes/` and runs only by name:
##
##     MERRY_OWL_FROM=0 MERRY_OWL_CITIES=12 tools/test.sh probes/merry_owl_badges_kept.gd    (prints MO lines)
##
## `MERRY_OWL_SECONDS=0` leaves the walks out, and `MERRY_OWL_ASKS=1` prints every ask as well (`MO ask`: the
## city, the place, whether he is sited and the microseconds), so two trees are compared ask by ask.
##
## **What it measures**, on generated cities as the game stands them (`RunCity.build()`, the day
## started by the events' manager, every body on the map), with the cyclist owed every
## `INTERVAL` seconds (`--force`): she walks the main road's sidewalk from the middle of the map, south
## and then north, `SECONDS` seconds each way at her walking pace, the manager's tick run by hand. Of every
## badge that goes up: whether it came down with no cyclist (`withdrawn`), and whether the cyclist it
## brought was drawn in her view before he was gone (`never seen` where not). The first city is run
## seed 1147869818, the one the finding names; the others are `MERRY_OWL_FROM` onwards of a fixed
## stream. Each city stands one day, day 1 for the finding's and days 1 to 14 in turn for the rest.
##
## **What she sees moves with her** (`FakeViewFocus`): the camera's centre `Stroller.CAMERA_LOOK_AHEAD` the way she
## walks, with the margin a walking camera's drawing can stand off it. Her own camera answers nothing here, since the
## walk moves her by hand.
##
## **And of the check itself**, on the same ground, from `ASKS` places a city on the sidewalks, each
## asked of a director of its own: how often he is sited, how long the ask takes, and, for each time
## he is sited, whether one of `ARRIVALS` places she can stand on within the badge's reach, drawn
## anywhere in their tiles and not at their middles, has no way to bring him as far as her (`_comes()`); and of the
## route he is sited on, whether it is cut before it is level with her (`sited short of her`) and whether the road of
## the street she is on a sidewalk of lies between it and her (`sited over the road`).

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const THE_FINDINGS_SEED := 1147869818
const INTERVAL := 2.0
const STEP := 1.0 / 20.0
const SECONDS := 40.0
const ASKS := 100
const ARRIVALS := 100
## How far short of her a route may end that something right behind her cuts: his body's reach (12 px) and the pixel
## `Navigator.trim()` cuts it to.
const TRIMMED := 13.0

func run(t: TestRunner) -> void:
	var from := int(OS.get_environment("MERRY_OWL_FROM"))
	var cities := maxi(1, int(OS.get_environment("MERRY_OWL_CITIES")))
	var total := {}
	for i in range(from, from + cities):
		var city_seed := THE_FINDINGS_SEED if i == 0 else absi(hash("merry-owl:%d" % i))
		var day := 1 if i == 0 else 1 + i % Tuning.RUN_LENGTH_DAYS
		var counts := _one_city(t, city_seed, day)
		print("MO city %d seed %d day %d: %s" % [i, city_seed, day, counts])
		for key: String in counts:
			total[key] = float(total.get(key, 0.0)) + float(counts[key])
	print("MO TOTAL from %d, %d cities: %s" % [from, cities, total])
	t.check(true, "printed")

func _one_city(t: TestRunner, city_seed: int, day: int) -> Dictionary:
	var run_state := RunCity.started_run(city_seed)
	run_state.header().set_day(day)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	var builder := RunCity.new_builder()
	builder.force_a_row("cyclist", INTERVAL)
	RunCity.build(city, run_state, CityGenerator.generate(city_seed, Lattices.game()), builder)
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
	var counts := {"badges": 0, "withdrawn": 0, "came": 0, "never seen": 0}
	var start := CrowdLanes.arterial_pavement(city.map())
	start.y = city.map().world_size().y * 0.5
	her.global_position = start
	events.start_day(spec, rng, consumed, start)
	for way: Vector2 in [Vector2.DOWN, Vector2.UP]:
		_walk(events, her, start, way, counts)
	_ask(city.map(), day, city_seed, counts)
	her.free()
	city.free()
	return counts

## Walks her from `start` along `way`, counting the badges and what became of each into `counts`.
func _walk(events: EventManager, her: Stroller, start: Vector2, way: Vector2,
		counts: Dictionary) -> void:
	her.global_position = start
	her.velocity = way * Tuning.WALK_SPEED
	var focus := FakeViewFocus.new()
	var margin := VisibleView.margin_after(Tuning.WALK_SPEED / Engine.physics_ticks_per_second)
	events.use_view_focus(focus)
	var up: Array[PendingWarning] = []
	var coming := {}
	var seconds := OS.get_environment("MERRY_OWL_SECONDS")
	for tick in int((SECONDS if seconds == "" else float(seconds)) / STEP):
		her.global_position += her.velocity * STEP
		focus.move_to(her.global_position + way * Stroller.CAMERA_LOOK_AHEAD, margin)
		var before := events.instances().duplicate()
		events._physics_process(STEP)
		for warning in events.pending_warnings():
			if warning.row().id() == "cyclist" and not up.has(warning):
				up.append(warning)
				counts["badges"] += 1
		for warning: PendingWarning in up.duplicate():
			if events.pending_warnings().has(warning):
				continue
			up.erase(warning)
			if warning.was_withdrawn():
				counts["withdrawn"] += 1
				var place := PendingWarning.down_her_line(events.world.city_map(), warning.row(),
						her.global_position, way, events.visible_view())
				print("MO WITHDRAWN at %.2fs walking %s, her at tile %s: %s" % [tick * STEP, way,
						events.world.map().world_to_tile(her.global_position), "no place" if place == Vector2.INF
						else "a place at tile %s refused" % events.world.map().world_to_tile(place)])
			else:
				counts["came"] += 1
		for instance in events.instances():
			if instance.row_id() == "cyclist" and not before.has(instance):
				coming[instance.get_instance_id()] = false
		var view := Rect2(her.global_position - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
		var here := {}
		for instance in events.instances():
			var id := instance.get_instance_id()
			if coming.has(id):
				here[id] = true
				if view.intersects(_drawn(instance)):
					coming[id] = true
		for id: int in coming.keys():
			if not here.has(id):
				if not coming[id]:
					counts["never seen"] += 1
				coming.erase(id)

static func _drawn(instance: EventInstance) -> Rect2:
	var box := EventFootprints.footprint_of(Shipped.rows().by_id("cyclist"))
	return Rect2(instance.global_position + box.position, box.size)

## Asks a director for the cyclist from `ASKS` places of the sidewalks, and of each time he is sited
## asks what the arrival would find from `ARRIVALS` places she can be at by then.
func _ask(map: CityMap, day: int, city_seed: int, counts: Dictionary) -> void:
	for key: String in ["asked", "sited", "sited usec", "refused usec", "worst usec", "sited with a hole", "arrivals",
			"no place", "stuck at his place", "cut before her view", "cut before her", "sited short of her",
			"sited over the road"]:
		counts[key] = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("merry-owl:asks:%d" % city_seed)
	var later := RandomNumberGenerator.new()
	var prints := OS.get_environment("MERRY_OWL_ASKS") != ""
	var cyclist := EventSpawner.as_warned(Shipped.rows().by_id("cyclist"))
	var navigator := Navigator.new(map)
	var she_walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var size := map.size_in_tiles()
	var no_plans: Array[EventPlan] = []
	while counts["asked"] < ASKS:
		var tile := Vector2i(rng.randi_range(0, size.x - 1), rng.randi_range(0, size.y - 1))
		if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or not map.passable(tile, she_walks):
			continue
		var her := _in_the_tile(map, tile, rng)
		var ways: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
		var way := ways[rng.randi_range(0, 3)]
		if not map.passable(tile + Vector2i(way) * 3, she_walks):
			continue
		var director := EventDirector.new(Shipped.rows(), map)
		director.force("cyclist", INTERVAL)
		var stream := RandomNumberGenerator.new()
		stream.seed = 1
		director.start_day(maxi(day, 2), FakeWalkEvents.new().set_plans(no_plans), stream,
				DaySpec.DirectorSends.THE_DAYS_ROWS)
		var began := Time.get_ticks_usec()
		var due := director.due(10.0, her, way * Tuning.WALK_SPEED)
		var took := Time.get_ticks_usec() - began
		counts["asked"] += 1
		counts["refused usec" if due.size() < 2 else "sited usec"] += took
		counts["worst usec"] = maxi(counts["worst usec"], took)
		if prints:
			print("MO ask %d %d %s %d %d" % [city_seed, counts["asked"], her, due.size(), took])
		if due.size() < 2:
			continue
		later.seed = hash("merry-owl:arrivals:%d:%d" % [city_seed, counts["asked"]])
		counts["sited"] += 1
		var path: PackedVector2Array = due[1]
		var direction := (path[0] - path[1]).normalized()
		counts["sited short of her"] += int((path[1] - her).dot(direction) > TRIMMED)
		counts["sited over the road"] += int(_the_road_is_between(map, her, path[0], direction))
		var hole := false
		var tried := 0
		while tried < ARRIVALS:
			tried += 1
			var there := her + Vector2.from_angle(later.randf_range(0.0, TAU)) \
					* sqrt(later.randf()) * Tuning.RUN_SPEED * cyclist.warned_for()
			var on := map.world_to_tile(there)
			if not map.in_bounds(on) or not map.passable(on, she_walks) \
					or not navigator.clear_line(her, there, she_walks):
				continue
			counts["arrivals"] += 1
			# The camera leads her up to `Stroller.CAMERA_LOOK_AHEAD` the way she goes.
			var led := there + Vector2.from_angle(later.randf_range(0.0, TAU)) * later.randf() \
					* Stroller.CAMERA_LOOK_AHEAD
			var wrong := _comes(map, navigator, cyclist, there, direction, VisibleView.around(led, null), her)
			if wrong != "" and prints:
				print("MO WRONG %s: her %s led %s down %s place %s of map %s" % [wrong, there, led, direction,
						PendingWarning.down_her_line(map, cyclist, there, direction, VisibleView.around(led, null), her), map.world_size()])
			if wrong != "":
				counts[wrong] += 1
				hole = true
		if hole and prints:
			print("MO hole %d %d" % [city_seed, counts["asked"]])
		if hole:
			counts["sited with a hole"] += 1

static func _in_the_tile(map: CityMap, tile: Vector2i, rng: RandomNumberGenerator) -> Vector2:
	var ground := map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE))
	return ground.position + Vector2(rng.randf(), rng.randf()) * ground.size

## What is wrong with his arrival for her at `her`, his badge put up with her at `warned_at`, and the camera showing `seen`, by the arrival's own calls
## (`EventsAhead._warn_down_her_line()`), or "" where he comes as far as her.
static func _comes(map: CityMap, navigator: Navigator, def: EventDef, her: Vector2,
		direction: Vector2, seen: VisibleView, warned_at: Vector2) -> String:
	var place := PendingWarning.down_her_line(map, def, her, direction, seen, warned_at)
	if place == Vector2.INF:
		return "no place"
	var route := navigator.trim(PendingWarning.route_down_her_line(map, place, her, direction),
			EventInstance.mover_for(def))
	if route.size() < 2:
		return "stuck at his place"
	var box := EventFootprints.footprint_of(def)
	var view := seen.camera_view()
	var length := route[0].distance_to(route[1])
	var ridden := 0.0
	while ridden <= length:
		var at := route[0].move_toward(route[1], ridden)
		if view.intersects(Rect2(at + box.position, box.size)):
			return "cut before her" if (route[1] - her).dot(direction) > TRIMMED else ""
		ridden += 2.0
	return "cut before her view"

## Whether she stands on a sidewalk of a street running along `direction` and the whole of its road lies between her
## column of it and that of `at`.
static func _the_road_is_between(map: CityMap, her: Vector2, at: Vector2, direction: Vector2) -> bool:
	var street := map.lattice().streets(absf(direction.y) > absf(direction.x))
	var one := street.coordinate_at(her.x if street.runs_up() else her.y)
	var other := street.coordinate_at(at.x if street.runs_up() else at.y)
	var offset := street.offset_at(one)
	if offset < 0 or street.is_road(offset):
		return false
	var roads := 0
	for tile in range(mini(one, other) + 1, maxi(one, other)):
		roads += int(street.is_road(street.offset_at(tile)))
	return roads >= street.road()
