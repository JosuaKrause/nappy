extends "res://tests/probes/walk_rows.gd"
## What comes on her screen on a walk: 10 cities, days 1, 3, 5, 8, 11 and 13. Each day is planned and walked as
## `walk_rows.gd` does it (the longest route out from her door and home again); every tenth tick each placed thing
## inside her view (`Tuning.VIEW_HALF_EXTENT`) is counted once a walk. The day's scenery is read off the city stood
## for the same seed and day. Prints `OG day kind walks things`: on how many of the 10 walks at least one came on the
## screen, and how many different ones all ten walks together showed; `OGS day kind samples of`, the samples with one
## on the screen. Copied into tests/probes/ to run, see README.md.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const CITIES := 10
const DAYS: Array[int] = [1, 3, 5, 8, 11, 13]

func run(t: TestRunner) -> void:
	for day in DAYS:
		var walks := {}
		var things := {}
		var on_screen := {}
		var samples := 0
		for i in CITIES:
			samples += _one_walk(t, day, i, walks, things, on_screen)
		for kind: String in things:
			print("OG %d %s %d %d" % [day, kind, walks[kind], things[kind]])
			print("OGS %d %s %d %d" % [day, kind, on_screen[kind], samples])
	t.check(true, "census ran")

func _one_walk(t: TestRunner, day: int, i: int, walks: Dictionary, things: Dictionary, on_screen: Dictionary) -> int:
	var the_day := _Day.planned(day, i)
	var map := the_day.map
	var drawing := _Drawing.new(the_day.dawn.unit_draw())
	var plans: Array[EventPlan] = the_day.dawn.events().placements()
	plans.append_array(the_day.seals)
	plans.append_array(the_day.region_plan.wall_plans())
	plans.append_array(the_day.region_plan.door_plans())
	var walk := WalkEvents.new()
	walk.take(plans, CalmAreas.of(map), the_day.doors, null, the_day.dawn.locations(), null, drawing.draw)
	var world := EventWorld.new(EventSurroundings.new().reading(Shipped.rows()).in_the_city(map))
	world.use_run(RunState.new())
	world.use_plan_builder(GamePlanBuilder.over(map))
	var siting := SitingMaker.new(world, walk).make(day, the_day.tree, EventScheduler.row_ground(map), true)
	var director := EventDirector.new(Shipped.rows(), map)
	var director_rng := RandomNumberGenerator.new()
	director_rng.seed = hash("walk_rows director:%d:%d" % [i, day])
	director.start_day(day, FakeWalkEvents.new().set_plans(plans), director_rng, DaySpec.DirectorSends.THE_DAYS_ROWS,
			siting)
	drawing.walked_by(walk, director, siting)
	var scenery := _scenery(t, day, i)
	var route := _longest_route(the_day.tree)
	if route.size() < 2:
		return 0
	var path := route.duplicate()
	var back := route.duplicate()
	back.reverse()
	path.append_array(back)
	var at: Vector2 = path[0]
	var seen := {}
	var tick := 0
	var samples := 0
	drawing.join(drawing.at_the_start(at))
	for k in range(1, path.size()):
		while at.distance_to(path[k]) > Tuning.WALK_SPEED * TICK:
			var velocity: Vector2 = at.direction_to(path[k]) * Tuning.WALK_SPEED
			at += velocity * TICK
			tick += 1
			drawing.join(drawing.near(at, map.world_to_tile(at)))
			var due := director.due(TICK, at, velocity)
			if not due.is_empty():
				_count(seen, "sent:" + (due[0] as EventDef).id(), tick)
			director.site_what_is_on_her_way(TICK, at, velocity)
			if tick % 10 != 0:
				continue
			samples += 1
			var view := Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
			var now := {}
			for plan in walk.plans():
				if plan.is_placed() and view.has_point(plan.placed_at()):
					_count(seen, plan.row_id(), plan)
					now[plan.row_id()] = true
			for kind: String in scenery:
				for place: Vector2 in scenery[kind]:
					if view.has_point(place):
						_count(seen, kind, place)
						now[kind] = true
			for kind: String in now:
				on_screen[kind] = int(on_screen.get(kind, 0)) + 1
	for kind: String in seen:
		walks[kind] = int(walks.get(kind, 0)) + 1
		things[kind] = int(things.get(kind, 0)) + (seen[kind] as Dictionary).size()
		if not on_screen.has(kind):
			on_screen[kind] = 0
	return samples

static func _count(seen: Dictionary, kind: String, which: Variant) -> void:
	if not seen.has(kind):
		seen[kind] = {}
	seen[kind][which] = true

## Where the day's scenery stands, by kind: the city's props, its fixtures, its litter, its closures and its playgrounds.
func _scenery(t: TestRunner, day: int, i: int) -> Dictionary:
	var map := CityGenerator.generate(BASE + i * STEP, Lattices.game())
	var city := RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, RunCity.started_run(BASE + i * STEP), map)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("census:%d:%d" % [i, day])
	city.start_day(state, day, rng)
	var places := {}
	for node in city.props():
		var prop := node as Prop
		var fixture := node as FixtureSprite
		var kind := "prop:" + (str(Prop.Kind.keys()[prop.kind()]) if prop else node.get_class())
		if fixture:
			kind = "fixture"
		_put(places, kind, node.global_position)
	for litter in Litter.placed(map, day):
		_put(places, "litter", litter.position)
	for closure in city.streets().closures():
		_put(places, "closure:" + str(RoadClosure.Kind.keys()[closure.kind()]), closure.cause_centre(map))
		for mouth in closure.mouth_centres(map):
			_put(places, "closure:barrier", mouth)
	var size := map.size_in_tiles()
	for y in size.y:
		for x in size.x:
			var name := str(GameEnums.TileType.keys()[map.tile_at(Vector2i(x, y))])
			if name in ["PLAYGROUND", "FOREST", "SQUARE", "PARK", "HOME", "ALLEY", "COURTYARD"]:
				_put(places, "tile:" + name, map.tile_to_world(Vector2i(x, y)))
	city.free()
	return places

static func _put(places: Dictionary, kind: String, at: Vector2) -> void:
	if not places.has(kind):
		places[kind] = []
	(places[kind] as Array).append(at)
