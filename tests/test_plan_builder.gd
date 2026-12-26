extends RefCounted
## `PlanBuilder`, the entry a recipe sites an authored row by (`place_at()`): the day's spacing,
## asked of the builder the game makes (`GamePlanBuilder.over()`) over the cached generated map of a
## seed with no city round it, since the spacing reads the candidate, the plans standing and the map
## alone. And which way `build()` faces a parked vehicle, over a hand-laid street.

const MapCache := preload("res://tests/city_map_cache.gd")
const SEED := 4242
const StreetMap := preload("res://tests/fixtures/street_map.gd")

func run(t: TestRunner) -> void:
	_test_place_at_sites_a_row_only_where_the_days_spacing_leaves_room(t)
	_test_a_parked_vehicle_heads_the_way_its_lane_goes(t)
	_test_a_man_sweeping_his_street_turns_his_back_on_the_road_at_a_corner(t)
	_test_a_stalls_front_looks_to_the_nearer_junction(t)
	_test_a_route_keeps_a_period_of_the_streets_it_crosses_from_the_wall(t)
	_test_a_route_cut_short_near_the_wall_behind_it_is_refused(t)
	_test_a_beat_is_as_long_as_the_side_of_the_block_its_street_runs_along(t)
	_test_a_car_drives_the_way_of_its_lane_down_its_line(t)

## **A car built on a street drives on the right**: from a tile of each lane of a street running up and of one running
## across, whatever the stream says, it goes the way that lane goes, down the lane's own line.
func _test_a_car_drives_the_way_of_its_lane_down_its_line(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], lattice)
	var builder := GamePlanBuilder.over(map)
	var middle := lattice.box_origin(Vector2i.ONE * 5) - Vector2i.ONE * 3
	for up: bool in [true, false]:
		var street := lattice.streets(up)
		for lane in street.road_lanes():
			var across := street.start_of(5) + lane
			var tile := Vector2i(across, middle.y) if up else Vector2i(middle.x, across)
			var line := CrowdLanes.lane_centre(street, 5, lane)
			var goes := CrowdLanes.road_direction(street, lane)
			for stream in 4:
				var rng := RandomNumberGenerator.new()
				rng.seed = stream
				var plan := builder.build(Shipped.rows().by_id("police_patrol"), tile, rng)
				var walks := plan.walks() if plan != null else PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
				var way := walks[0].direction_to(walks[1])
				t.check(way.is_equal_approx(Vector2(0.0, goes) if up else Vector2(goes, 0.0))
						and is_equal_approx(walks[0].x if up else walks[0].y, line),
						"from %s it drives %s down its lane's line at %.0f (%s)" % [tile, way, line, walks])

## **A parked vehicle heads the way the traffic beside it goes** (inbox #2332 in
## pebbly-otter), on each of the four sidewalks a street has:
## every row that parks is built on one tile of each. Its heading spends no draw of the day's
## stream, so a seed's day is the same day. A row that stands at the curb and is no vehicle, and a
## wreck, which lies across its street, keep the facing a plan starts with.
func _test_a_parked_vehicle_heads_the_way_its_lane_goes(t: TestRunner) -> void:
	var map := FakeStreetMap.new()
	var corner := Lattices.game().box_origin(Vector2i.ONE * 2)
	var box := Lattices.game().box_size()
	map.lay_a_street(corner + Vector2i(0, box.y), 4, true)
	map.lay_a_street(corner + Vector2i(box.x, 0), 4, false)
	var curbs: Array[Array] = [
			[Vector2i(1, box.y + 1), Vector2.DOWN, "west"],
			[Vector2i(box.x - 2, box.y + 1), Vector2.UP, "east"],
			[Vector2i(box.x + 1, 1), Vector2.LEFT, "north"],
			[Vector2i(box.x + 1, box.y - 2), Vector2.RIGHT, "south"]]
	var builder := GamePlanBuilder.over(map)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var stream := rng.state
	for curb in curbs:
		var tile: Vector2i = corner + curb[0]
		for id: String in ["delivery_van", "ice_cream_van", "repair_van", "moving_van", "night_raid"]:
			var parked := builder.build(Shipped.rows().by_id(id), tile, rng)
			t.check(parked.faces() == curb[1], "%s on the %s sidewalk heads %s (%s)"
					% [id, curb[2], curb[1], parked.faces()])
		for id: String in ["food_cart", "burnt_out_car"]:
			var other := builder.build(Shipped.rows().by_id(id), tile, rng)
			t.check(other.faces() == Vector2.RIGHT, "%s on the %s sidewalk is not turned (%s)"
					% [id, curb[2], other.faces()])
	t.check(rng.state == stream, "and no heading spends a draw of the day's stream")

## **The man with the leaf blower sweeps the sidewalk and not the road** (`LookSpec.facing_along_its_street()`): on each corner of a
## junction the tile he faces is no road.
func _test_a_man_sweeping_his_street_turns_his_back_on_the_road_at_a_corner(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], lattice)
	var builder := GamePlanBuilder.over(map)
	var rng := RandomNumberGenerator.new()
	var box := lattice.box_rect(Vector2i.ONE * 5)
	for corner: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i.ONE]:
		var tile := box.position + corner * (box.size - Vector2i.ONE)
		var plan := builder.build(Shipped.rows().by_id("leaf_blower"), tile, rng)
		var ahead := tile + Vector2i(plan.faces())
		t.check(absf(plan.faces().x) == 1.0 and not map.is_carriageway(ahead) and not map.is_crossing(ahead) and not box.has_point(ahead),
				"on the corner %s he faces %s, away from the road" % [corner, plan.faces()])

## **The market stall's front looks along its sidewalk to the junction that is nearer**, on a street running either way.
func _test_a_stalls_front_looks_to_the_nearer_junction(t: TestRunner) -> void:
	var map := FakeStreetMap.new()
	var lattice := Lattices.game()
	var past_the_box := lattice.box_origin(Vector2i.ONE * 2) + lattice.box_size()
	var block := lattice.sizes().block()
	map.lay_a_street(Vector2i(past_the_box.x - lattice.box_size().x, past_the_box.y), block.y, true)
	map.lay_a_street(Vector2i(past_the_box.x, past_the_box.y - lattice.box_size().y), block.x, false)
	var rng := RandomNumberGenerator.new()
	var builder := GamePlanBuilder.over(map)
	var stall := Shipped.rows().by_id("market_stall")
	var up_the_street := past_the_box - Vector2i(lattice.box_size().x - 1, 0)
	var across := past_the_box - Vector2i(0, lattice.box_size().y - 1)
	for case: Array in [[up_the_street + Vector2i(0, 1), Vector2.UP], [up_the_street + Vector2i(0, block.y - 2), Vector2.DOWN],
			[across + Vector2i(1, 0), Vector2.LEFT], [across + Vector2i(block.x - 2, 0), Vector2.RIGHT]]:
		var tile: Vector2i = case[0]
		var placed := builder.build(stall, tile, rng)
		t.check(placed.faces() == case[1], "the stall at %s looks %s (%s)" % [tile, case[1], placed.faces()])

## `PlanBuilder.place_at()`, the entry a recipe sites an authored row by, keeps the day's spacing:
## on a tile the same row already holds (the day's spacing refuses it: a body inside another's
## `EVENT_SPACING_ANY`) it answers null, and with the tile free of every other plan it answers the
## placement. The mast row stands for any catalogue row here; the spacing asks the candidate and the
## plans standing, not which row it is.
func _test_place_at_sites_a_row_only_where_the_days_spacing_leaves_room(t: TestRunner) -> void:
	var map := MapCache.of(SEED)
	var def := Shipped.rows().mast()
	var walled: Array[Rect2i] = []
	var tile := Vector2i(-1, -1)
	for candidate_tile in map.tiles_of_type(GameEnums.TileType.SIDEWALK):
		if SpawnSiting.is_legal_ground(map, candidate_tile, walled) \
				and not map.is_obstructed(candidate_tile):
			tile = candidate_tile
			break
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var none: Array[EventPlan] = []
	var builder := GamePlanBuilder.over(map)
	var first := builder.place_at(def, tile, rng, none)
	t.check(first != null and first.is_placed(),
			"with no plan standing, `place_at()` sites the row on a free sidewalk tile")
	if not first:
		return
	var crowded: Array[EventPlan] = [first]
	t.check(builder.place_at(def, tile, rng, crowded) == null,
			"on the tile a placed plan already holds, `place_at()` answers null")
	var far := Vector2i(-1, -1)
	for candidate_tile in map.tiles_of_type(GameEnums.TileType.SIDEWALK):
		if SpawnSiting.is_legal_ground(map, candidate_tile, walled) \
				and not map.is_obstructed(candidate_tile) and map.tile_to_world(candidate_tile) \
				.distance_to(first.placed_at()) > EventScheduler.EVENT_SPACING_ANY + 600.0:
			far = candidate_tile
			break
	var elsewhere := builder.place_at(def, far, rng, crowded)
	t.check(far != Vector2i(-1, -1) and elsewhere != null,
			"on a tile well clear of it, `place_at()` sites the row")

## **A route keeps one block of the streets it crosses from the city's wall** (`room_along()`): on a lattice whose
## streets up are seven wide and across six on blocks of eight (periods of 15 and 14 tiles), the 11 blocks make a map of
## 172 by 160 tiles, and a route running up or down the screen leaves 14 tiles at its end, one running across it 15.
func _test_a_route_keeps_a_period_of_the_streets_it_crosses_from_the_wall(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], Lattices.seven_up_six_across(8, 2))
	var builder := GamePlanBuilder.over(map)
	t.check(map.size_in_tiles() == Vector2i(172, 160), "the map is %s tiles" % [map.size_in_tiles()])
	t.check(builder.room_along(Vector2i(10, 10), Vector2i.DOWN) == 160 - 1 - 10 - 14,
			"a route going down from y = 10 has room until 14 tiles short of the wall")
	t.check(builder.room_along(Vector2i(100, 100), Vector2i.UP) == 100 - 14,
			"and one going up from y = 100 until 14 tiles from the top")
	t.check(builder.room_along(Vector2i(10, 10), Vector2i.RIGHT) == 172 - 1 - 10 - 15,
			"one going across from x = 10 has room until 15 tiles short of the wall")
	t.check(builder.room_along(Vector2i(100, 100), Vector2i.LEFT) == 100 - 15,
			"and one going back from x = 100 until 15 tiles from the left")

## **A route that starts near the wall behind it and is cut short is refused**, since it would finish against
## the wall: on the lattice of `_test_a_route_keeps_a_period_of_the_streets_it_crosses_from_the_wall()`, each row
## that goes along a street, built at x = 8 on a street running across, is refused where its `within` ends at
## x = 14 (a tile short of the 15 a route running across keeps from the wall behind it, which `room_along()` does not
## measure) and sited where `within` runs on to x = 24, ending 15 or more tiles from the wall.
func _test_a_route_cut_short_near_the_wall_behind_it_is_refused(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], Lattices.seven_up_six_across(8, 2))
	var builder := GamePlanBuilder.over(map)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var across := map.lattice().streets(false)
	# A car drives the way of its lane, so it is built on the lane that goes east.
	var on_its_lane := Vector2i(8, across.start_of(across.index_at(16)) + CrowdLanes.road_lane(across, 1.0))
	var cut_short := Rect2i(Vector2i.ZERO, Vector2i(15, 160))
	var room := Rect2i(Vector2i.ZERO, Vector2i(25, 160))
	for id: String in ["dog_walker", "homeless_yeller", "chatting_mother", "police_patrol", "abduction",
			"military_convoy"]:
		var def := Shipped.rows().by_id(id)
		var tile := on_its_lane if def.drives() else Vector2i(8, 16)
		t.check(def.route().kind() == RouteSpec.Kind.ALONG_STREET, "%s goes along a street" % id)
		t.check(builder.build(def, tile, rng, cut_short) == null,
				"%s, cut short at x = 14, finishes 14 tiles from the wall and is refused" % def.id())
		var sited := builder.build(def, tile, rng, room)
		t.check(sited != null and map.world_to_tile(sited.walks()[1]).x >= 15,
				"%s with room to x = 24 is sited, ending 15 or more tiles from the wall" % def.id())

## **A pacing row's beat is as long as the side of the block it walks along**, so it runs from any tile of a street
## into the junction at its end whichever way the street goes: the shouting man and the chatting mother, each built
## at the middle of a street running up and of one running across, in the middle of a map of blocks deeper than they
## are wide.
func _test_a_beat_is_as_long_as_the_side_of_the_block_its_street_runs_along(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], lattice)
	var builder := GamePlanBuilder.over(map)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	t.check(lattice.block_size().x != lattice.block_size().y, "a block's two sides differ (%s)" % lattice.block_size())
	for running_up: bool in [true, false]:
		var street := map.street_network().by_key(Vector3i(5, 5, 1 if running_up else 0)).tile_rect()
		var tile := Vector2i(street.position.x, street.get_center().y) if running_up \
				else Vector2i(street.get_center().x, street.position.y)
		var side := lattice.block_size().y if running_up else lattice.block_size().x
		for id: String in ["homeless_yeller", "chatting_mother"]:
			var walks := builder.build(Shipped.rows().by_id(id), tile, rng).walks()
			var walked := (map.world_to_tile(walks[1]) - map.world_to_tile(walks[0])).abs()
			t.check(walked == (Vector2i(0, side) if running_up else Vector2i(side, 0)),
					"%s paces %d tiles on a street running %s (%s)" % [id, side, "up" if running_up else "across", walked])
