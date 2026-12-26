extends RefCounted
## The city as the world the baby stands in (`WorldContext`): what its bodies charge her at a spot,
## and how much faster the calm ground fills her sleepiness than the street does.
##
## **A real `City`, built over a map from the cache** (`tests/city_map_cache.gd`), because the
## guarantees are the city's own wiring: the city answers the baby from the sets its simulation was
## stood with (`SimulationBuilder.in_the_city()`, `WorldContext.use_excitement_sources()`), the
## events' among them, and `City.sleepiness_multiplier()` maps a calm tile to the calm curve
## through the lot it lies in. Everything the baby asks of her
## world, a suite on `Baby` answers with a stand-in (`tests/test_baby_world.gd`); a stand-in cannot
## drop a line the city wires. What the meter does with the answers is `tests/test_meters.gd`'s.
## The city's streets also decay at half speed while she carries the resistance's package
## (`City.decay_multiplier()`), which is the city's own answer to the baby and held nowhere else;
## the director's setting the flag is `tests/test_resistance_steps.gd`'s.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEED := 4216201080
const MapCache := preload("res://tests/city_map_cache.gd")

func run(t: TestRunner) -> void:
	var run := RunCity.started_run(SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	var builder := RunCity.new_builder()
	builder.leave_out(true, true, false)
	var map := MapCache.of(SEED)
	var laid := _the_edges_of(map)
	RunCity.build(city, run, map, builder)
	_test_a_live_event_charges_the_spot_it_stands_on(t, city)
	_test_calm_ground_fills_sleepiness_faster_than_the_street(t, city)
	_test_the_camera_framing_is_less_the_look_ahead_it_is_handed(t, city)
	_test_carrying_the_package_halves_every_streets_decay(t, city, run)
	_test_a_walk_is_handed_only_while_its_park_is_unused(t, city, run)
	_test_the_light_and_the_power_reach_every_street_lamp(t, city)
	_test_a_built_city_still_hands_out_the_edges_its_map_laid(t, city, laid)
	city.free()

## Each block's open ground's edge as `map` hands it out, by block.
func _the_edges_of(map: CityMap) -> Dictionary:
	var edges := {}
	for block: Vector2i in map.plans_by_block():
		if map.layout_of(block).has_open_ground():
			edges[block] = map.calm_edge(block)
	return edges

## **In a built city an ask makes no second edge** (`CityMap.calm_edge()`): after the city has been built and
## days dressed on it, every calm area's edge is the object the finished map handed out before. Building a
## city takes a scene's edges off and on again (`CityMap.witness_only()`), which must drop none.
func _test_a_built_city_still_hands_out_the_edges_its_map_laid(t: TestRunner, city: City,
		laid: Dictionary) -> void:
	var now := _the_edges_of(city.map())
	var same := 0
	for block: Vector2i in laid:
		same += 1 if is_same(laid[block], now.get(block)) else 0
	t.check(not laid.is_empty() and same == laid.size(),
			"every one of the %d calm areas is answered by the edge laid once (%d)" % [laid.size(), same])

## **The city wires its lamps**: every lamp it stands, the parks' and those at the city's edge among them, hears the one switch, the day's light reaches that
## switch, and a scene set in the blackout cuts it with the signals' power, the glass and the light on the
## ground of every lamp with it.
func _test_the_light_and_the_power_reach_every_street_lamp(t: TestRunner, city: City) -> void:
	var lamps := city.map().fixtures().of_kind(Fixture.Kind.STREET_LAMP).size()
	for kind: String in ["ParkThing", "QuayLantern", "CityEdge"]:
		lamps += city.find_children("*", kind, true, false).filter(func(node: Node) -> bool: return node.has_node("Glass")).size()
	var switch := city.street_lamps()
	t.check(lamps > 0 and switch.glowing.get_connections().size() == lamps,
			"every one of the city's %d lamps hears its switch (%d)"
			% [lamps, switch.glowing.get_connections().size()])
	# The lamps' own: a light for people on foot lays its glow through the same class (`test_walk_light.gd`), and so do the lamps
	# inside the tunnel, which burn by day too (`test_city_edge.gd`). A way out of the city has two lanterns on one piece.
	var second_lanterns := city.find_children("*", "CityEdge", true, false).filter(func(node: Node) -> bool: return node.has_node("Glass")).size()
	var shines := city.find_children("*", "LampShine", true, false).filter(_is_a_lamps_own)
	t.check(shines.size() == (lamps + second_lanterns) * 2, "each with its glass and its light on the ground (%d)" % shines.size())
	city.set_daylight(1.0)
	t.check(_shown(shines) == 0, "by day none is shown (%d)" % _shown(shines))
	city.set_daylight(0.0)
	t.check(_shown(shines) == shines.size(), "at dusk every one is (%d)" % _shown(shines))
	city.start_the_signals(0.0, true)
	t.check(_shown(shines) == 0, "and a blackout takes glass and ground light together (%d)" % _shown(shines))

static func _is_a_lamps_own(shine: Node) -> bool:
	var lamp := shine.get_parent()
	return lamp is FixtureSprite or lamp is ParkThing or lamp is QuayLantern \
			or (lamp is CityEdge and shine.name != &"LampsInside")

## How many of `shines` are shown.
static func _shown(shines: Array[Node]) -> int:
	var count := 0
	for shine: LampShine in shines:
		count += 1 if shine.visible else 0
	return count

## **A day's tutorial route is handed only while its park is unused** (what the city dresses the day
## with, `DayStreets.tutorial_route()`, read after `City.start_day()`): day 2's ends at the second
## park, so after she settled in the first park the day still gets its route, and after she settled
## in the second park it gets none, an ordinary day on which that park is spoiled as any is. Day 3
## walks no route at all. The city is dressed on a map of its own for each ask, a copy of the cache's.
func _test_a_walk_is_handed_only_while_its_park_is_unused(t: TestRunner, city: City,
		run: RunState) -> void:
	var map := city.map()
	var ground := map.tutorial_ground()
	if ground == null:
		t.check(false, "the city's map lays a tutorial ground")
		return
	city.use_tutorial_walks(TutorialWalks.on(map))
	var first_park := ground.walks()[0].park_block()
	var second_park := ground.walks()[1].park_block()
	run.header().set_day(2)
	var on_day_two := _dressed_with(city, 2)
	t.check(_dressed_with(city, 3) == null, "a day that walks no route is handed none")
	t.check(on_day_two != null and on_day_two.park_block() == second_park,
			"day 2 is handed the route that ends at the second park")
	GivenRun.settled(run, 1, first_park)
	on_day_two = _dressed_with(city, 2)
	t.check(on_day_two != null and on_day_two.park_block() == second_park,
			"settled in the first park, day 2 is handed the same route")
	GivenRun.settled(run, 1, second_park)
	t.check(_dressed_with(city, 2) == null, "settled in the second park, day 2 is handed none")
	GivenRun.settled(run, 1, Vector2i(-1, -1))
	city.use_tutorial_walks(null)

## The tutorial route `city` dresses day `day` with: the day started (`City.start_day()`) and the
## route the day's streets then hold, null where the day walks none.
func _dressed_with(city: City, day: int) -> TutorialRoute:
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), day)
	var rng := RandomNumberGenerator.new()
	rng.seed = day
	city.start_day(state, day, rng, DaySpec.for_day(day))
	return city.streets().tutorial_route()

## Carrying the resistance's package makes every street after it decay slower
## (`City.RESISTANCE_PACKAGE_DECAY_MULTIPLIER`): the city's answer to the baby at a spot, read before
## the run's flag is set and after. The flag is set on the run the city was handed; what sets it, the
## director's completing the package's task, is `tests/test_resistance_steps.gd`'s.
func _test_carrying_the_package_halves_every_streets_decay(t: TestRunner, city: City,
		run: RunState) -> void:
	var somewhere := city.map().tile_to_world(Vector2i(10, 10))
	var before := city.decay_multiplier(somewhere)
	run.resistance().pick_up_package()
	t.close_to(city.decay_multiplier(somewhere), before * City.RESISTANCE_PACKAGE_DECAY_MULTIPLIER,
			"every street decays slower once she carries the package", 0.001)
	run.resistance().put_down_package()
	t.close_to(city.decay_multiplier(somewhere), before,
			"and as before once she has put it down", 0.001)

## An event placed in the city's own manager, whose field reaches the spot it stands on, is in what
## the city says charges her there: the events' set is among the city's.
func _test_a_live_event_charges_the_spot_it_stands_on(t: TestRunner, city: City) -> void:
	var spot := Vector2.ZERO
	t.check(city.excitement_sources_at(spot).is_empty(),
			"before any event is live nothing charges her at the spot")
	var def := Shipped.rows().by_id("cyclist")
	var instance := EventInstance.new()
	instance.setup(def, spot)
	RunCity.events(city).world.take_in(instance)
	var charged := 0.0
	for pair: Array in city.excitement_sources_at(spot):
		charged += pair[1]
	t.check(instance.source().contribution_at(spot) > 0.0,
			"the event's own field reaches the spot it stands on")
	t.check(charged > 0.0,
			"and the city lists it among what charges her there (%.2f/s)" % charged)
	RunCity.events(city).world.let_go(instance)
	instance.free()

## On a calm tile the city answers the calm curve for the lot the tile lies in (more than the street's
## 1.0), at the lot's rim as in its middle; on a walkable tile that is not calm it answers 1.0.
func _test_calm_ground_fills_sleepiness_faster_than_the_street(t: TestRunner, city: City) -> void:
	var map: CityMap = city.map()
	var asked := 0
	for anchor: Vector2i in map.zone_anchors():
		var ground := map.lot_rect(anchor)
		var blocks := map.lot_blocks(anchor).get_area()
		# The corner, where the middle of the house block across the street is nearer than the park's own.
		for tile: Vector2i in [ground.position, ground.end - Vector2i.ONE, ground.get_center()]:
			if Tile.is_calm(map.tile_at(tile)) and map.calm_blocks_now().has(anchor) \
					and map.starting_purpose(anchor) != GameEnums.BlockPurpose.COURTYARD:
				asked += 1
				t.close_to(city.sleepiness_multiplier(map.tile_to_world(tile)), Tuning.sleepiness_calm_multiplier(blocks),
						"on calm ground she gains at the calm curve for its lot of %d blocks (%s)" % [blocks, tile], 0.0001)
	t.check(asked >= 3, "the city has a park of several blocks, asked at two corners and its middle (%d)" % asked)
	var ordinary := Vector2i(-1, -1)
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if ordinary.x < 0 and map.tile_at(Vector2i(x, y)) == GameEnums.TileType.SIDEWALK:
				ordinary = Vector2i(x, y)
	t.check(ordinary.x >= 0 and city.sleepiness_multiplier(map.tile_to_world(ordinary)) == 1.0,
			"and on an ordinary sidewalk it is the plain 1.0")

## The framing of the whole city is the map grown by the band painted outside it, less the reach of
## a glance the caller hands in: a longer look-ahead pulls each edge in by exactly the difference.
func _test_the_camera_framing_is_less_the_look_ahead_it_is_handed(t: TestRunner, city: City) -> void:
	var none := city.camera_bounds(0.0)
	var led := city.camera_bounds(46.0)
	t.check(none.size.is_equal_approx(city.map().world_size()
			+ Vector2.ONE * 2.0 * city.map().outside_depth() * float(Tuning.TILE_SIZE)),
			"with no look-ahead the framing is the map and its whole border band")
	t.check(led.position.is_equal_approx(none.position + Vector2.ONE * 46.0)
			and led.size.is_equal_approx(none.size - Vector2.ONE * 92.0),
			"each edge comes in by the look-ahead it is handed")
