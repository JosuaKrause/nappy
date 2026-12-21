extends RefCounted
## gentle-otter: what the whole encounter lands on her, standing still from an empty meter, over the real
## patrol routes of generated cities.
##
## A heated `police_patrol` is driven down each of the first `ROUTES_PER_CITY` real patrol routes of a city's
## day-8 map (`PlanBuilder._along_street_path()`, the routes the director sends a patrol ahead of her on, read by
## `_patrol_routes()`), her standing on a sidewalk beside the route at three places along it
## (`FRACTIONS`), through the manager's own steps with no lights: the car's approach and stop, the man's notice,
## walk, stop and walk back, and the car driving on, until it has left her field. What the day's events land on
## her is the whole cost, since she stands still and decays nothing (`Baby.EXCITEMENT_DECAY_IDLE` is 0).
## Printed per city (`GENTLE_OTTER_ENCOUNTER`): the encounters played out, the least and the worst, then pooled.
## Her stand-in is a `Stroller` with the camera the game gives her, handed to the manager as the game hands it
## (`StrollerViewFocus`, her camera's place on the tick), and the probe has the manager look through it each tick
## (`EventManager.step_what_is_ahead()`): a vehicle lets its men out only where all of them can be seen in her
## view (`EventInstance._would_stand_in_her_view()`), so a view that does not follow her stops cars that would stop
## for her in play.
## **An encounter that does not finish** ends within the probe's forty seconds of play with no man out and done,
## and is counted in one of four ways, none of which adds to the least or the worst:
## - **Created inside its notice distance** (`BORN_NEAR`): the route starts nearer her than the car notices from
##   and the car drove on without letting a man out.
## - **Drove on from further off** (`DROVE_ON`): the same for a route that starts outside it.
## - **Stood** (`STOOD`): it stood where it was for the forty seconds, short of a junction box's entry line, with
##   her within `GiveWay.CAR_ZEBRA_WAIT_RADIUS` along of the paint of the zebra on the box's far side, so it holds at
##   the box as at a red light (`EventCarDriving._room_to_its_line()`) and, outside its notice distance, never
##   notices her. It is the zebra's give-way rule working as written for a woman standing there for forty seconds.
## - **Man not done** (`MAN_NOT_DONE`): a man out and not done by the forty seconds.
##
## **It is a measurement, not a test**: the suite's check held the worst over three cities' routes under
## `Tuning.METER_MAX` by a margin of 10 and the least over his stop alone, and asked for twenty encounters
## "played out", figures that the routes the generator lays move. The rule they stood in for is held on a drawn
## lane, where it is exact: `tests/test_pursuer_on_foot.gd`,
## `_test_the_whole_encounter_from_calm_costs_what_its_lane_gives`, which holds the whole cost to what the
## lane's distances and speeds give. This probe reads generated cities because a measurement must come from a
## city the generator can produce.
##
## **Its figures are stale when any of these changes**: the patrol row or its heat (`EventCatalogue`), the
## man's row, his stop (`EventCatalogue.OFFICER_STOP_EXCITEMENT`, `Tuning.OFFICER_STOP_SECONDS`) or his notice, the
## car's driving (`EventCarDriving`), `Tuning.METER_MAX`, the street layout or the generator.
## Run: tools/test.sh probes/gentle_otter_whole_encounter.gd   (prints GENTLE_OTTER_ENCOUNTER lines)

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 60.0
## The cities the figures are read over: the three the suite once held (4242, 90210, 314159) and five more.
const SEEDS: Array[int] = [4242, 90210, 314159, 7, 31337, 555, 77, 1301]
## How many of a city's real patrol routes are driven, and the fractions of a route her place is at.
const ROUTES_PER_CITY := 6
const FRACTIONS: Array[float] = [0.4, 0.6, 0.8]
## How many patrol routes are read off a city, the stride in tiles of the sidewalk spots she is stood on to
## find them, and the shortest route that counts.
const PATROL_ROUTES := 12
const PATROL_SPOT_STRIDE := 5
const SHORTEST_ROUTE := 400.0

func run(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(Shipped.rows().by_id("police_patrol"), Tuning.RESISTANCE_GOAL)
	var pooled := Tally.new()
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 8)
		map.repaint(state)
		var rig := _city_with_her(t, 8, seed_value, map)
		var city: City = rig[0]
		var her: Stroller = rig[1]
		var tally := Tally.new()
		for route: PackedVector2Array in _patrol_routes(seed_value, map).slice(0, ROUTES_PER_CITY):
			var along := (route[1] - route[0]).normalized()
			for fraction: float in FRACTIONS:
				var at := _beside(map, route[0].lerp(route[1], fraction), along)
				if at == Vector2.INF:
					continue
				her.global_position = at
				(her.get_node("CameraTickPlace") as CameraTickPlace).hold_at(Stroller.view_centre_of(her))
				var played := await _the_whole_encounter(t, city, her, hot, route)
				var landed: float = played["landed"]
				var kind: Tally.Kind = played["kind"]
				tally.add(kind, landed)
				pooled.add(kind, landed)
		print("GENTLE_OTTER_ENCOUNTER city %d: %s" % [seed_value, tally.line()])
		her.free()
		city.free()
	print("GENTLE_OTTER_ENCOUNTER pooled over %d cities: %s" % [SEEDS.size(), pooled.line()])

## The encounters of a city or of all of them: how many played out, how many did not, the least and the worst.
class Tally extends RefCounted:
	## How an encounter ended: it finished; the car was created already inside its notice distance of her and
	## drove on without stopping; it drove on without stopping for her from further off; it stood where it was for
	## the whole forty seconds with no man out; or a man was out and not done.
	enum Kind { FINISHED, BORN_NEAR, DROVE_ON, STOOD, MAN_NOT_DONE }

	var counts: Array[int] = [0, 0, 0, 0, 0]
	var least := INF
	var worst := 0.0

	func add(kind: Kind, landed: float) -> void:
		counts[kind] += 1
		if kind == Kind.FINISHED:
			least = minf(least, landed)
			worst = maxf(worst, landed)

	func line() -> String:
		var ends := "did not finish: %d created inside its notice and drove on, %d drove on from further off, %d stood, %d with a man out and not done" \
				% [counts[Kind.BORN_NEAR], counts[Kind.DROVE_ON], counts[Kind.STOOD], counts[Kind.MAN_NOT_DONE]]
		if counts[Kind.FINISHED] == 0:
			return "none finished; " + ends
		return "%d finished, %s; least %.1f, worst %.1f" % [counts[Kind.FINISHED], ends, least, worst]

## A real city on `map` (the generated map of `seed_value`) in the tree, over a run of its own, its events told
## it is `day`, and a stand-in for her at a sidewalk beside a building, returned as `[city, her]`.
func _city_with_her(t: TestRunner, day: int, seed_value: int, map: CityMap) -> Array:
	var run := RunCity.started_run(seed_value)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map)
	var no_plans: Array[EventPlan] = []
	RunCity.events(city).start_recipe(no_plans, DaySpec.for_day(day), day, Vector2.ZERO)
	# A `Stroller` with the camera the game gives her (not the current one, as the rigs build it), so that the
	# view the events ask "can she see it" of is the game's: `StrollerViewFocus`, her camera's place on the tick.
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.add_to_group("player")
	RunCity.events(city).use_player(her)
	RunCity.events(city).use_view_focus(StrollerViewFocus.new(her))
	her.global_position = _a_sidewalk(map)
	return [city, her]

## The centre of a sidewalk tile on an east-west street, well inside the map and off the home block.
func _a_sidewalk(map: CityMap) -> Vector2:
	var middle := map.size_in_tiles() / 2
	for radius in range(0, 40):
		for dx in range(-radius, radius + 1):
			var tile := middle + Vector2i(dx, radius)
			if map.tile_at(tile) == GameEnums.TileType.SIDEWALK and not map.is_on_home_block(tile) \
					and map.pavement_inward(tile).y != 0:
				return map.tile_to_world(tile)
	return map.tile_to_world(middle)

## Real `police_patrol` routes on `map`, day 8's, those at least `SHORTEST_ROUTE` long: the routes the director
## sends a patrol ahead of her on (`EventDirector.due()`, the row forced), down the carriageway lane that drives
## toward her and past her, for her standing on sidewalk tiles spread over the map and walking along her street.
func _patrol_routes(seed_value: int, map: CityMap) -> Array[PackedVector2Array]:
	var director := EventDirector.new(Shipped.rows(), map)
	director.force("police_patrol", 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var no_plans: Array[EventPlan] = []
	director.start_day(8, FakeWalkEvents.new().set_plans(no_plans), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	var routes: Array[PackedVector2Array] = []
	var size := map.size_in_tiles()
	for y in range(3, size.y, PATROL_SPOT_STRIDE):
		for x in range(1, size.x, PATROL_SPOT_STRIDE):
			var tile := Vector2i(x, y)
			var inward := map.pavement_inward(tile)
			if inward == Vector2i.ZERO or routes.size() >= PATROL_ROUTES:
				continue
			var heading := Vector2(inward.y, inward.x) * (1.0 if (x + y) % 2 == 0 else -1.0)
			var due := director.due(1.0, map.tile_to_world(tile), heading * Tuning.WALK_SPEED)
			if due.size() < 2:
				continue
			var path := due[1] as PackedVector2Array
			if path[0].distance_to(path[path.size() - 1]) >= SHORTEST_ROUTE:
				routes.append(path)
	return routes

## A walkable sidewalk point beside `at` across a route running `along`: the nearest sidewalk tile to either side
## within a street's width, or `Vector2.INF`.
func _beside(map: CityMap, at: Vector2, along: Vector2) -> Vector2:
	var across := Vector2i(along.orthogonal().round())
	var from := map.world_to_tile(at)
	var on_its_line := Vector2(absf(along.x), absf(along.y)) * at
	for k in range(1, Lattices.game().widest_street() + 1):
		for side: int in [1, -1]:
			var tile := from + across * side * k
			if map.in_bounds(tile) and map.tile_at(tile) == GameEnums.TileType.SIDEWALK:
				return on_its_line + Vector2(absf(float(across.x)), absf(float(across.y))) * map.tile_to_world(tile)
	return Vector2.INF

## Drives one heated patrol down `route` at her where she stands in `city`, through the manager's own steps with
## no lights, until it has let its man out, he is done, and the car has left her field or is gone, or 40s have
## passed, which leaves a car still standing beside her for her at a zebra she waits at, quiet, since it has not
## left her. Answers what landed on her, or -1 when the car never stopped for her or its man was not done.
## Everything the encounter put in the world is retired.
func _the_whole_encounter(t: TestRunner, city: City, her: Node2D, hot: EventDef,
		route: PackedVector2Array) -> Dictionary:
	var events := RunCity.events(city)
	events.world.surroundings().stopping_at(null)
	var car := events.spawn_extra(hot, route[0], route)
	events.use_player(her)
	var landed := 0.0
	var officer: EventInstance = null
	var elapsed := 0.0
	while elapsed < 40.0:
		events.step_what_is_ahead(STEP)
		events.step_the_encounters(STEP)
		events.check_hard_fails()
		elapsed += STEP
		landed += events.excitement_sources().total_at(her.global_position) * STEP
		if officer == null and MenLetOut.first_of(events, car) != null:
			officer = MenLetOut.first_of(events, car)
		var out_of_reach := car.global_position.distance_to(her.global_position) \
				> hot.heard_within() + hot.ground_shape().reach()
		var his_man_is_back := officer != null and (not is_instance_valid(officer) or officer.is_gone())
		if car.is_gone() or car.is_on_its_way_out() or (his_man_is_back and out_of_reach):
			break
	var finished := officer != null and (not is_instance_valid(officer) or officer.is_gone())
	var kind := Tally.Kind.FINISHED
	if officer == null:
		if car.is_gone() or car.is_on_its_way_out():
			kind = Tally.Kind.BORN_NEAR if route[0].distance_to(her.global_position) <= hot.notice_within() \
					else Tally.Kind.DROVE_ON
		else:
			kind = Tally.Kind.STOOD
	elif not finished:
		kind = Tally.Kind.MAN_NOT_DONE
	for instance: EventInstance in events.instances().duplicate():
		events.retire(instance)
	# The tick after the retiring sweeps them out of the world.
	await PhysicsTicks.pass_ticks(t, 1)
	return {"landed": landed, "kind": kind}
