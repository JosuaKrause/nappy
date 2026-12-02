extends RefCounted
## **Whether the food cart pinches her sidewalk**: a cart stood at the kerb of a sidewalk a route runs
## along, she walking the lane it leaves open, against the same walk with the cart taken away. The
## design of the cart (cozy-raven, section 5) prices it by the lane it takes rather than by its small
## field, so it rests on the crowd funnelling into that lane at the cart; this measures whether it
## does. Not a suite, it prints rather than asserts:
##
##     tools/test.sh probes/cozy_raven_food_cart_pinch.gd > out.txt
##     grep -E '^(PINCH|WALKERS) ' out.txt
##
## Per seed, a real city through the real day order (`CityState.begin_day()`, `City.start_day()`,
## `EventManager.start_day()`), on a day of act I, of act II and of act III. On each day `SITES` kerb
## tiles of sidewalks the day's routes run along (`RouteTree.carries_a_route()`), each in the middle of
## its block and with no body on its footway within `CLEAR_TILES`, are walked twice on the same crowd
## seed: once with the cart stood on the kerb tile (`EventManager.spawn_extra()`, which records its
## body where the crowd's walkers read it) before the crowd is started, once without. She walks the
## middle of the open lane, the frontage tile's centre (32px from the cart's centre), `PASS_HALF` px
## either side of the cart, `PASSES_EACH_WAY` passes each way, after `WARM_UP` ticks standing. The
## crowd is stepped by its whole tick (`Crowd._physics_process()`) at the 30Hz physics step.
##
## Printed per day, with and without the cart, and each way she walks (east or south, west or north):
##
## - `PINCH day cart way passes bumps bumps_per_pass crowd_points_per_pass bumps_near
##   bumps_near_per_pass points_near_per_pass`: contacts with walkers (`EventBus.crowd_bumped`) and
##   the points the crowd's bodies charge her (`Crowd.sources()`, summed at her each tick, before the
##   walking decay; a contact's startle is in it), over the whole pass and over the part of it within
##   `NEAR` px of the cart along the street;
## - `WALKERS day cart came went_round clipped turned_back waited_s`: what walkers of the lane the
##   cart stands in did on reaching it: passed it in the other lane (more than the two bodies' 21px
##   across from its centre), passed through its place, turned round within `NEAR` px of it, and the
##   seconds they stood still within `NEAR` px of it.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const RUN_SEED := 2
const SEEDS: Array[int] = [4242, 1, 7, 99, 13, 2024]
const DAYS: Array[int] = [3, 5, 9]
const SITES := 2
const PASSES_EACH_WAY := 5
const PASS_HALF := 160.0
const WARM_UP := 150
const STEP := 1.0 / 30.0
## How far either side of the cart along its footway no body may stand, in tiles.
const CLEAR_TILES := 5
## How near the cart, along the street, a walker counts as at it.
const NEAR := 96.0
## The cart's body and a walker's, together: a walker nearer the cart's centre than this across the
## street is passing through its place.
const THROUGH := 21.0

var _bumps := 0
## Where she was at each contact, in the order they came.
var _bumped_at: Array[Vector2] = []
## [day, cart, way] -> [passes, bumps, points, bumps near the cart, points near the cart]
var _pinch := {}
## [day, cart] -> [came, went_round, clipped, turned_back, waited_seconds]
var _walkers := {}

func run(t: TestRunner) -> void:
	EventBus.crowd_bumped.connect(_on_bump)
	var cart := _cart()
	var sites_walked := 0
	for seed_value in SEEDS:
		var run := RunCity.started_run(RUN_SEED)
		var library := AtlasLibrary.new()
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var builder := RunCity.new_builder()
		var drawn := DrawnView.on(t)
		builder.use_the_drawn_view(drawn)
		builder.use_the_crowds_screen(ScreenCrowdView.new(t, drawn), CrowdTiming.new())
		RunCity.build(city, run, CityGenerator.generate(seed_value), builder, false, library)
		for day in DAYS:
			sites_walked += _a_day(t, city, run, cart, seed_value, day)
		RunCity.crowd(city)._player = null
		RunCity.crowd(city).use_focus(null)
		city.free()
	EventBus.crowd_bumped.disconnect(_on_bump)
	for key: Array in _pinch.keys():
		var row: Array = _pinch[key]
		var passes: int = row[0]
		var per := 1.0 / maxf(1.0, float(passes))
		print("PINCH %d %s %s %d %d %.3f %.2f %d %.3f %.2f" % [key[0], key[1], key[2], passes, row[1],
				float(row[1]) * per, float(row[2]) * per, row[3], float(row[3]) * per,
				float(row[4]) * per])
	for key: Array in _walkers.keys():
		var row: Array = _walkers[key]
		print("WALKERS %d %s %d %d %d %d %.1f" % [key[0], key[1], row[0], row[1], row[2], row[3],
				row[4]])
	t.check(sites_walked > 0, "there were sites to walk (%d)" % sites_walked)

func _on_bump(at: Vector2) -> void:
	_bumps += 1
	_bumped_at.append(at)

## The cart as the design writes it: a 14px solid body at the kerb, walked round, and its field.
## Drawn here in an existing picture, since what is measured is the crowd at it, not the look.
func _cart() -> EventDef:
	var row := EventDraft.new("food_cart_pinch_rig")
	row.look(LookSpec.of(EventDef.Look.DELIVERY_VAN))
	row.body(BodySpec.solid(GroundShape.point(14.0)).walked_round().parked())
	row.ground([GameEnums.TileType.SIDEWALK])
	row.in_the_lane(EventDef.Pavement.AT_THE_KERB)
	row.field(FieldSpec.of(10.0, 16.0, 38.0))
	row.warning(WarningSpec.lasting(1.0))
	return row.build()

func _a_day(t: TestRunner, city: City, run: RunState, cart: EventDef, seed_value: int,
		day: int) -> int:
	run.header().set_day(day)
	var state := run.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(city.map().plans_by_block(), day)
	city.start_day(state, day, _rng(seed_value, day, "closures"))
	RunCity.events(city).start_day(DaySpec.for_day(day), _rng(seed_value, day, "events"), [],
			city.map().doorstep_world_position())
	var player := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	player.add_child(camera)
	t.add_child(player)
	player.set_physics_process(false)
	player.set_process(false)
	player.add_to_group("player")
	player.global_position = city.map().doorstep_world_position()
	RunCity.events(city).use_player(player)
	var sites := _sites(city, seed_value, day)
	for i in sites.size():
		for with_cart: bool in [true, false]:
			_walk_a_site(city, player, cart, sites[i], day, with_cart,
					"%d:%d:%d" % [seed_value, day, i])
	player.free()
	return sites.size()

## Kerb tiles of sidewalks the day's routes run along, mid-block, with a clear footway either side.
func _sites(city: City, seed_value: int, day: int) -> Array[Vector2i]:
	var map := city.map()
	var tree := city.streets().route_tree()
	var found: Array[Vector2i] = []
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or map.is_on_home_block(tile):
				continue
			if tree == null or not tree.carries_a_route(tile):
				continue
			var inward := map.pavement_inward(tile)
			if inward == Vector2i.ZERO or not map.is_street(tile - inward) \
					or map.tile_at(tile - inward) == GameEnums.TileType.SIDEWALK:
				continue
			var along := Vector2i(absi(inward.y), absi(inward.x))
			var along_coordinate := tile.x if along.x != 0 else tile.y
			var in_block := posmod(along_coordinate - Tuning.STREET_WIDTH, CityMap.period())
			if in_block != 3 and in_block != 4:
				continue
			var clear := true
			for k in range(-CLEAR_TILES, CLEAR_TILES + 1):
				for across: Vector2i in [tile, tile + inward]:
					var probe_tile := across + along * k
					if map.is_obstructed(probe_tile) or not map.is_walkable(probe_tile):
						clear = false
			if clear:
				found.append(tile)
	var picked: Array[Vector2i] = []
	if found.is_empty():
		return picked
	var rng := _rng(seed_value, day, "sites")
	var stride := maxi(1, floori(float(found.size()) / SITES))
	for i in SITES:
		picked.append(found[mini(found.size() - 1, i * stride + rng.randi_range(0, stride - 1))])
	return picked

func _walk_a_site(city: City, player: Stroller, cart: EventDef, kerb: Vector2i, day: int,
		with_cart: bool, label: String) -> void:
	var map := city.map()
	var inward := map.pavement_inward(kerb)
	var along := Vector2(absf(float(inward.y)), absf(float(inward.x)))
	var cart_at := map.tile_to_world(kerb)
	var lane_at := map.tile_to_world(kerb + inward)
	var made: EventInstance = null
	if with_cart:
		made = RunCity.events(city).spawn_extra(cart, cart_at)
	var her := lane_at - along * PASS_HALF
	_stand(city, player, her)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("food-cart-pinch:%s" % label)
	var crowd := RunCity.crowd(city)
	crowd.start_day(day, rng, her)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd._player = player
	crowd.use_focus(StrollerFocus.new(player))
	crowd.use_bus(EventBus)
	var kerb_lane := CityMap.corridor_offset(kerb.y if along.x != 0.0 else kerb.x)
	var vertical := along.y != 0.0
	var walkers := _walkers.get([day, with_cart], [0, 0, 0, 0, 0.0]) as Array
	var tracked := {}
	for tick in WARM_UP:
		player.velocity = Vector2.ZERO
		crowd._physics_process(STEP)
		_watch(crowd, cart_at, vertical, kerb_lane, tracked, walkers)
	var way := 1.0
	for pass_index in PASSES_EACH_WAY * 2:
		var bumps_before := _bumped_at.size()
		var points := 0.0
		var points_near := 0.0
		var heading := along * way
		var steps := int(ceil(PASS_HALF * 2.0 / (Tuning.WALK_SPEED * STEP)))
		for tick in steps:
			her += heading * Tuning.WALK_SPEED * STEP
			_stand(city, player, her)
			player.velocity = heading * Tuning.WALK_SPEED
			crowd._physics_process(STEP)
			var near := absf((her - cart_at).dot(along)) <= NEAR
			for pair: Array in crowd.sources().sources_at(her):
				points += float(pair[1]) * STEP
				if near:
					points_near += float(pair[1]) * STEP
			_watch(crowd, cart_at, vertical, kerb_lane, tracked, walkers)
		var walker_way := "east_or_south" if way > 0.0 else "west_or_north"
		var key := [day, with_cart, walker_way]
		var bumps_near := 0
		for i in range(bumps_before, _bumped_at.size()):
			if absf((_bumped_at[i] - cart_at).dot(along)) <= NEAR:
				bumps_near += 1
		var row := _pinch.get(key, [0, 0, 0.0, 0, 0.0]) as Array
		row[0] = int(row[0]) + 1
		row[1] = int(row[1]) + _bumped_at.size() - bumps_before
		row[2] = float(row[2]) + points
		row[3] = int(row[3]) + bumps_near
		row[4] = float(row[4]) + points_near
		_pinch[key] = row
		way = -way
	_walkers[[day, with_cart]] = walkers
	if made != null:
		RunCity.events(city).retire(made)
		RunCity.events(city)._streaming.retire_finished()

## What each walker of the cart's lane does at the cart: `tracked` holds, per walker, its along
## offset from the cart last tick and its direction when it came within `NEAR`.
func _watch(crowd: Crowd, cart_at: Vector2, vertical: bool, kerb_lane: int, tracked: Dictionary,
		walkers: Array) -> void:
	for agent in crowd.agents():
		var lane := agent.lane()
		if lane.kind() != CrowdAgent.Kind.WALKER or lane.is_vertical() != vertical:
			continue
		var offset := agent.global_position - cart_at
		var along := offset.y if vertical else offset.x
		var across := offset.x if vertical else offset.y
		if absf(across) > 64.0:
			continue
		var id := agent.get_instance_id()
		if not tracked.has(id):
			if lane.lane_index() != kerb_lane or absf(along) > NEAR or absf(along) < NEAR - 24.0 \
					or signf(along) == signf(lane.direction()):
				continue
			tracked[id] = [along, lane.direction()]
			walkers[0] = int(walkers[0]) + 1
			continue
		var seen: Array = tracked[id]
		var before: float = seen[0]
		if absf(along) <= NEAR and agent.speed() < 5.0:
			walkers[4] = float(walkers[4]) + STEP
		if signf(along) != signf(before) and before != 0.0:
			if absf(across) > THROUGH:
				walkers[1] = int(walkers[1]) + 1
			else:
				walkers[2] = int(walkers[2]) + 1
			tracked.erase(id)
			continue
		if lane.direction() != float(seen[1]):
			walkers[3] = int(walkers[3]) + 1
			tracked.erase(id)
			continue
		if absf(along) > NEAR + 32.0:
			tracked.erase(id)
			continue
		seen[0] = along

func _stand(city: City, player: Stroller, at: Vector2) -> void:
	player.global_position = at
	RunCity.events(city).visible_view().look(Rect2(at - Tuning.VIEW_HALF_EXTENT,
			Tuning.VIEW_HALF_EXTENT * 2.0), null)

func _rng(seed_value: int, day: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [seed_value, day, stream])
	return rng
