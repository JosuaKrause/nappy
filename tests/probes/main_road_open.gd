extends RefCounted
## Measurement probe for "the main road is never closed" (inbox #1186): what an ordinary day stands
## on the main road's carriageway, and what its region boundary crossings are. Not a suite: it
## prints numbers rather than asserting relationships, so it lives under `tests/probes/`, where the
## runner never discovers it, and runs only by name:
##
##     tools/test.sh probes/main_road_open.gd
##
## **Forty seeds, every ordinary day, totalled apart for the days before the wall
## (`Tuning.REGION_WALL_FIRST_DAY`) and from it**: the six `tests/test_regions.gd`
## maps' seeds and thirty-four more at `5000 + i * 7919`. Each day is the morning as
## `DayDirector` plans it: the city's streets (`City.start_day()`), then the events
## (`EventManager.start_day()`). For every seed and day:
##
## - **`PLAN`**: the main road's boundary crossings, how many are doors, how many gates hold a car
##   (zero), and how many carriageway tiles of the main road a wall body covers (zero);
## - **`DAY`**: the closures on a main-road segment (zero) and every placed body that closes ground
##   (`EventPlan.obstructs()`) whose disc (`EventPlan.blocking_radius()` round `body_at()`) covers a
##   tile of the main road's carriageway, by row: the survey of what else can close the road, which
##   `MainRoadOpenRule` keeps at zero.

const CITY_SCENE := preload("res://scenes/world/city.tscn")

static func _seeds() -> Array[int]:
	var found: Array[int] = []
	for i in 6:
		found.append(260917 + i * 137)
	for i in 34:
		found.append(5000 + i * 7919)
	return found

func run(t: TestRunner) -> void:
	var before := _fresh_totals()
	var from_the_wall := _fresh_totals()
	var rows := {}
	for seed_value in _seeds():
		var map := CityGenerator.generate(seed_value, Lattices.game())
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var totals := before if day < Tuning.REGION_WALL_FIRST_DAY else from_the_wall
			totals.seed_days += 1
			_day(t, map, seed_value, day, totals, rows)
	_print_totals("days before the wall", before)
	_print_totals("days from the wall", from_the_wall)
	for id: String in rows:
		print("TOTAL row on the main-road carriageway: %s x%d" % [id, rows[id]])
	t.check(true, "probe finished")

static func _fresh_totals() -> Dictionary:
	return {"seed_days": 0, "crossings": 0, "doors": 0, "holding": 0, "wall_tiles": 0,
			"closures_on_road": 0, "bodies": 0, "days_with_a_body": 0}

static func _print_totals(label: String, totals: Dictionary) -> void:
	print("TOTAL %s: %d seed-days over %d seeds" % [label, totals.seed_days, _seeds().size()])
	print("TOTAL %s: main-road crossings %d | doors %d | gates holding a car %d | wall-body carriageway tiles %d"
			% [label, totals.crossings, totals.doors, totals.holding, totals.wall_tiles])
	print("TOTAL %s: closures on the main road %d | bodies closing ground on its carriageway %d (days with one %d)"
			% [label, totals.closures_on_road, totals.bodies, totals.days_with_a_body])

## Whether `tile` is main-road carriageway: in the spine's own column, road or crossing paint.
static func _carriageway(map: CityMap, tile: Vector2i) -> bool:
	var corridor := map.main_road_corridor()
	if corridor < 0:
		return false
	var left := corridor * Lattices.up().period()
	if tile.x < left or tile.x >= left + Lattices.up().width():
		return false
	return map.is_carriageway(tile) or map.is_crossing(tile)

func _day(t: TestRunner, map: CityMap, seed_value: int, day: int, totals: Dictionary,
		rows: Dictionary) -> void:
	var spec := DaySpec.for_day(day)
	var run := RunCity.started_run(seed_value)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	var own := map.copy()
	RunCity.build(city, run, own)
	var state := CityState.new()
	state.begin_day(own.plans_by_block(), day)
	var closures_rng := RandomNumberGenerator.new()
	closures_rng.seed = hash("main-road-open-closures:%d:%d" % [seed_value, day])
	city.start_day(state, day, closures_rng)
	var events_rng := RandomNumberGenerator.new()
	events_rng.seed = hash("main-road-open-events:%d:%d" % [seed_value, day])
	var consumed: Array[String] = []
	RunCity.events(city).start_day(spec, events_rng, consumed)
	var plan := city.streets().region_plan()
	var crossings := 0
	for segment in RegionPlanner.boundary_segments(own):
		if own.is_main_road_segment(segment):
			crossings += 1
	var doors := 0
	for i in plan.door_segments().size():
		if own.is_main_road_segment(plan.door_segments()[i]):
			doors += 1
			if plan.gate_states()[i].holds_cars():
				totals.holding += 1
	var wall_tiles := 0
	for body in plan.wall_plans():
		wall_tiles += _tiles_on_the_road(own, body)
	var closures := 0
	for closure in city.streets().closures():
		if closure.street_key() != Vector3i.ZERO \
				and own.is_main_road_segment(own.street_network().by_key(closure.street_key())):
			closures += 1
	var bodies := 0
	for body in RunCity.events(city).plans():
		if not body.is_placed() or not body.obstructs():
			continue
		if _tiles_on_the_road(own, body) > 0:
			bodies += 1
			rows[body.row_id()] = int(rows.get(body.row_id(), 0)) + 1
			print("DAY seed %d day %d | %s at %s" % [seed_value, day, body.row_id(), body.placed_at()])
	totals.crossings += crossings
	totals.doors += doors
	totals.wall_tiles += wall_tiles
	totals.closures_on_road += closures
	totals.bodies += bodies
	totals.days_with_a_body += 1 if bodies > 0 else 0
	print("DAY seed %d day %d | crossings %d | doors %d | wall tiles %d | closures %d | bodies %d"
			% [seed_value, day, crossings, doors, wall_tiles, closures, bodies])
	city.free()

func _tiles_on_the_road(map: CityMap, body: EventPlan) -> int:
	var disc: Dictionary[Vector2i, bool] = {}
	EventScheduler.block_a_disc(map, disc, body.body_at(), body.blocking_radius())
	var count := 0
	for tile in disc:
		if _carriageway(map, tile):
			count += 1
	return count
