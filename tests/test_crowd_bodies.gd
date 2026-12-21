extends "res://tests/crowd_street_rig.gd"
## The crowd against the things standing in the street: a café's tables, a construction band, a
## parked van, a stall. *("yes every solid body should do that -- not necessarily force a turn
## around but at least avoid the solid".)*
##
## Kept apart from `crowd_rig.gd` because that file already holds the longest cases on disk and these
## all want the same rig: a crowd on a real generated map with **no day planned on it**, so
## `held` and `soft_sealed_tiles` are empty and the only thing standing anywhere is the
## body the test put there. No city is built around it (`Crowd.setup()` is handed a bare world, the
## map and its lights, as a task scene's rig hands it): this suite tests the crowd. The wiring that
## fills `CityMap.obstructed_tiles` from a real day is `EventManager`'s and is asked about by
## `test_crowd_bodies_on_a_real_day.gd`.
##
## The geometry tests place their agents by hand on a straight stretch this seed's map actually
## has, rather than on tile coordinates written down here: a map is generated and the streets it
## happens to grow are not a constant.

const MapCache := preload("res://tests/city_map_cache.gd")
const SEED := 4242
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	var map := MapCache.of(SEED)
	var crowd := a_crowd(t, map)

	_test_a_walker_steps_round_a_one_lane_body(t, crowd, map)
	_test_a_body_across_a_footway_turns_a_walker_where_it_meets_it(t, crowd, map)
	_test_a_body_in_a_lane_turns_a_car_and_leaves_the_oncoming_lane_alone(t, crowd, map)
	_test_a_one_piece_row_records_exactly_the_tiles_its_shape_covers(t, map)
	_test_a_crash_records_its_cars_and_not_the_pavements_beside_them(t, map)
	_test_a_walker_passes_a_crash_on_its_pavement(t, crowd, map)
	_test_a_row_at_the_kerb_leaves_both_lanes_driving(t, crowd, map)
	_test_a_van_on_a_street_across_turns_a_walker_rather_than_letting_it_by(t, crowd, map)
	_test_no_walker_stays_between_two_vans_three_tiles_apart(t, crowd, map)
	_test_a_row_across_the_whole_street_still_turns_a_car(t, crowd, map)
	_test_a_precinct_blocked_across_its_width_turns_walkers_round(t, crowd, map)
	_test_partial_bodies_in_neighbouring_rows_wall_a_precinct(t, crowd, map)
	_test_a_car_a_drawn_body_lands_on_is_recycled_out_of_view(t, crowd, map)

	free_crowd(crowd)

# ------------------------------------------------------------------- the rig ---

## Stands a solid body on `lanes` over the along tiles `[from, to]`, straight into the record the
## crowd reads. The rasterising of a real `GroundShape` into those tiles is `GroundShape.
## tiles_under()`'s own job and `EventManager`'s to call; what these tests are about is what the
## crowd does once the tiles are there.
func _stand_a_body(map: CityMap, corridor: int, lanes: Array, from: int, to: int) -> void:
	var tiles: Array[Vector2i] = []
	for lane: int in lanes:
		for along in range(from, to + 1):
			tiles.append(Vector2i(corridor * Lattices.up().period() + lane, along))
	map.obstruct_tiles(1, tiles)

## A body of `kind` the crowd accepts somewhere on this city's ordinary streets, whatever a day has
## sealed or held there: the first spot along any vertical corridor that the entry
## (`Crowd.add_recipe_actor()`) takes, or `null` when there is none.
func any_agent(crowd: Crowd, map: CityMap, kind: CrowdAgent.Kind, seed_value := 1) -> CrowdAgent:
	for corridor in range(1, CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.x) - 1):
		for tile in range(8, map.size_in_tiles().y - 8, 3):
			var lane := CrowdLanes.road_lane(Lattices.up(), 1.0) if kind == CrowdAgent.Kind.CAR else 0
			var centre := CrowdLanes.lane_centre(Lattices.up(), corridor, lane) if kind == CrowdAgent.Kind.CAR \
					else CrowdLanes.walker_lane_centre(Lattices.up(), corridor, lane, Lattices.up().sidewalk_lanes())
			var placed := crowd.add_recipe_actor("any-%d" % crowd.agent_count(), kind,
					Vector2(centre, map.grid().rows().start_of(tile)), Vector2.DOWN,
					60.0 if kind == CrowdAgent.Kind.WALKER else 130.0, seed_value)
			if placed["error"] == "":
				return placed["actor"]
	return null

## A seed that gives a walker pinned with it the door answer `answer`: the first roll of the seed is
## the one a placement draws its answer from (`WalkerStrategy.door_answer_for()`).
func seed_for_door_answer(answer: WalkerStrategy.DoorAnswer) -> int:
	for seed_value in range(1, 1000):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		if WalkerStrategy.door_answer_for(rng.randf()) == answer:
			return seed_value
	return -1

## Whether `car` is still driving in the positive direction down vertical corridor `corridor`: its
## heading is straight down the street and it is standing in that corridor.
func still_driving_down(car: CrowdAgent, corridor: int) -> bool:
	return car.heading().is_equal_approx(Vector2.DOWN) \
			and CrowdLanes.corridor_at(Lattices.up(), car.position.x) == corridor

## Walks the crowd for `seconds` with the field pinned on `at`, and reports what happened to
## `watched`: whether anybody was ever standing on a body's own tile, whether it ever stepped round
## one, and how far down and up the street it got.
##
## **Measured in world coordinates rather than as `_along()`**, because a turn swaps the axes: an
## agent that has taken a corner reports its distance across the old street as its distance along
## the new one, and a test reading that is comparing two different numbers.
func _walk(crowd: Crowd, map: CityMap, watched: CrowdAgent, at: Vector2,
		seconds: float) -> Dictionary:
	var inside := 0
	var stepped_round := false
	var deepest := watched.position.y
	var shallowest := watched.position.y
	var lane_x := watched.position.x
	crowd.use_focus(FakeCrowdFocus.new(at))
	for frame in int(round(seconds / STEP)):
		crowd.step(STEP)
		for agent in crowd.agents():
			if map.is_obstructed(map.world_to_tile(agent.position)):
				inside += 1
		# A walker that goes round a body leaves the lane it started in, onto the other lane of its
		# own footway, a tile over; nothing else a walker does on this stretch takes it off its line.
		stepped_round = stepped_round or (watched.lane().kind() == CrowdAgent.Kind.WALKER
				and absf(watched.position.x - lane_x) > Tuning.TILE_SIZE * 0.5)
		deepest = maxf(deepest, watched.position.y)
		shallowest = minf(shallowest, watched.position.y)
	return {"inside": inside, "stepped_round": stepped_round, "deepest": deepest,
			"shallowest": shallowest}

## Whether any along tile in `[from, to)` is inside a junction band.
func _a_junction_below(from: int, to: int) -> bool:
	for along in range(from, to):
		if Lattices.across().offset_at(along) >= 0:
			return true
	return false

## The cross-axis span of one footway of a vertical corridor, in world px — the ground a walker on
## that pavement stands on, kerb to frontage.
func _footway_span(corridor: int, near: bool) -> Vector2:
	var first: int = Lattices.up().sidewalk_lanes()[0 if near else 2]
	var last: int = Lattices.up().sidewalk_lanes()[1 if near else 3]
	var from := Lattices.up().start_px(corridor)
	return Vector2(from + Lattices.up().px_of(first), from + Lattices.up().px_of(last + 1))

# ------------------------------------------------------------- one lane taken ---

## A café on one lane of a footway is stepped round rather than turned away from: the other lane of
## the same pavement is clear, so the walker takes it, passes the body and comes back.
##
## The whole run is inside one block's length of street, with no junction in it, so what is being
## asked about is the sidestep and not the random corner turn a walker rolls at every junction.
func _test_a_walker_steps_round_a_one_lane_body(t: TestRunner, crowd: Crowd, map: CityMap) -> void:
	var run := a_straight_run(map, Lattices.game().block())
	t.check(run.x >= 0, "this city has a straight stretch of ordinary street to stand a body in")
	if run.x < 0:
		return
	var corridor := run.x
	var start := run.y
	var body_at := start + 5
	_stand_a_body(map, corridor, [0], body_at, body_at + 1)
	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()

	var walker := place_on(crowd, map, CrowdAgent.Kind.WALKER, corridor, 0,
			map.grid().rows().start_of(start) + 4.0, 1.0)
	var at := map.tile_to_world(Vector2i(corridor * Lattices.up().period() + 1, body_at))
	var walked := _walk(crowd, map, walker, at, 6.0)

	t.check(walked["inside"] == 0,
			"a walker never stands on a body's own tile while going round it (%d frames it did)"
			% walked["inside"])
	t.check(walked["stepped_round"],
			"and it does go round: the sidestep onto the other lane of its own footway is taken")
	t.check(walked["deepest"] > map.grid().rows().start_of(body_at + 2),
			"and it gets past the body rather than stopping at it (reached %.0f, body ends %.0f)"
			% [walked["deepest"], map.grid().rows().start_of(body_at + 2)])
	map.clear_day_obstructions()

# ---------------------------------------------------------- a whole footway ---

## A body across **both** lanes of one footway shuts that footway to a walker — and it shuts it
## *where it stands*, so the walker walks the pavement past the last junction, right up to the body,
## and turns round there. *(2026-09-19: "they should only give up if they touch an impassable
## wall".)* The other footway and the carriageway are untouched, which is the whole difference
## between a body and a seal.
##
## The predicate is asked directly as well as walked, for the reason the region-door test asks its
## own directly: whether `LaneStrategy.cannot_go_on()` refuses the ground is the question, and whether a randomly
## placed crowd happens to visit one exact tile inside a short window is not.
##
## **The junction before the body is what the walk is measured against**, rather than a distance in
## tiles: giving up at the last junction is exactly the behaviour this replaces, so the pavement
## between that junction and the body is the ground that used to be empty and now is not.
func _test_a_body_across_a_footway_turns_a_walker_where_it_meets_it(t: TestRunner, crowd: Crowd,
		map: CityMap) -> void:
	var run := a_straight_run(map, Lattices.across().period() + Lattices.game().block())
	t.check(run.x >= 0, "this city has a long enough stretch for a walker to turn in")
	if run.x < 0:
		return
	var corridor := run.x
	# Far enough down the run that a junction band lies between the walker and the body, **and**
	# that two tiles of plain pavement lie between that junction and the body — the ground a walker
	# that gave the street up at the junction never set foot on, which is what the walk below
	# counts. Landing the body against the junction's own last row leaves that window empty and the
	# count says nothing.
	var body_at := -1
	for along in range(run.y + 2, run.y + Lattices.across().period() + Lattices.game().block() - 1):
		if Lattices.across().offset_at(along - 1) >= 0 or Lattices.across().offset_at(along - 2) >= 0:
			continue
		if not _a_junction_below(run.y, along - 2):
			continue
		body_at = along
		break
	t.check(body_at > 0, "the run has a junction with pavement past it to stand a body on")
	if body_at < 0:
		return
	_stand_a_body(map, corridor, [0, 1], body_at, body_at + 1)
	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()

	var base := corridor * Lattices.up().period()
	var walker := place_on(crowd, map, CrowdAgent.Kind.WALKER, corridor, 0,
			map.grid().rows().start_of(run.y) + 4.0, 1.0)
	t.check(walker.lane().strategy().cannot_go_on(true, Vector2i(base + 0, body_at)),
			"a taken footway is shut to a walker on it, the way a soft seal is")
	t.check(not walker.lane().strategy().cannot_go_on(true, Vector2i(base + 4, body_at)),
			"and the other footway is not — a body takes a pavement, never a street")
	var car := place_on(crowd, map, CrowdAgent.Kind.CAR, corridor, 2,
			map.grid().rows().start_of(run.y), 1.0)
	t.check(not car.lane().strategy().cannot_go_on(true, Vector2i(base + 2, body_at)),
			"and neither is the carriageway under it")
	crowd.clear()
	walker = place_on(crowd, map, CrowdAgent.Kind.WALKER, corridor, 0,
			map.grid().rows().start_of(run.y) + 4.0, 1.0)

	# The last junction band before the body, which is where this walker used to give the street up.
	var last_junction := -1
	for along in range(body_at - 1, run.y - 1, -1):
		if Lattices.across().offset_at(along) >= 0:
			last_junction = along
			break
	t.check(last_junction > run.y,
			"there is a junction between the walker and the body to not turn at (%d)" % last_junction)

	# Walked by hand rather than through `_walk`, because the property is about the walker's own
	# footway rather than about the street: the **other** pavement is deliberately still open, so a
	# walker that turns at the junction, takes the crossing street and comes back onto this one on
	# the far footway has done exactly the right thing and is past the body's own along position.
	var at := map.tile_to_world(Vector2i(base + 1, body_at))
	var near := _footway_span(corridor, true)
	var inside := 0
	var past_the_junction := 0
	crowd.use_focus(FakeCrowdFocus.new(at))
	for frame in int(round(12.0 / STEP)):
		crowd.step(STEP)
		for agent in crowd.agents():
			if map.is_obstructed(map.world_to_tile(agent.position)):
				inside += 1
			if agent.position.x >= near.x and agent.position.x <= near.y \
					and agent.position.y > map.grid().rows().start_of(last_junction + 1) \
					and agent.position.y < map.grid().rows().start_of(body_at):
				past_the_junction += 1
	t.check(inside == 0,
			"nobody walks into a body that takes their whole footway (%d frames somebody did)"
			% inside)
	t.check(past_the_junction > 0,
			("and the pavement between that junction and the body carries people right up to it "
			+ "(%d walker-frames on it)") % past_the_junction)
	map.clear_day_obstructions()

# ----------------------------------------------------------------- a car lane ---

## A body in a car's own lane shuts that direction to it — one lane per direction and the oncoming
## one is not an option — so it turns at the last junction through the machinery a closure already
## uses. The oncoming lane is a different tile and keeps flowing, which is what this asks in the
## same breath: both cars are on the road at the same time and only one of them has anything in
## front of it.
func _test_a_body_in_a_lane_turns_a_car_and_leaves_the_oncoming_lane_alone(t: TestRunner, crowd: Crowd,
		map: CityMap) -> void:
	var run := a_straight_run(map, Lattices.across().period() + Lattices.game().block())
	t.check(run.x >= 0, "this city has a long enough stretch for a car to turn in")
	if run.x < 0:
		return
	var corridor := run.x
	var base := corridor * Lattices.up().period()
	var body_at := run.y + Lattices.across().period() + 2
	var blocked_lane: int = CrowdLanes.road_lane(Lattices.up(), 1.0)
	var open_lane: int = CrowdLanes.road_lane(Lattices.up(), -1.0)
	_stand_a_body(map, corridor, [blocked_lane], body_at, body_at + 1)
	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()

	var blocked := place_on(crowd, map, CrowdAgent.Kind.CAR, corridor, blocked_lane,
			map.grid().rows().start_of(run.y), 1.0)
	var oncoming := place_on(crowd, map, CrowdAgent.Kind.CAR, corridor, open_lane,
			map.grid().rows().start_of(body_at + 8), -1.0)
	t.check(blocked.lane().strategy().cannot_go_on(true, Vector2i(base + blocked_lane, body_at)),
			"a body in a car's lane is a wall to it")
	t.check(not oncoming.lane().strategy().cannot_go_on(true, Vector2i(base + open_lane, body_at)),
			"and the oncoming lane, which is a different tile, is untouched")

	var at := map.tile_to_world(Vector2i(base + blocked_lane, body_at))
	var oncoming_started := oncoming.position.y
	var walked := _walk(crowd, map, blocked, at, 10.0)
	t.check(walked["inside"] == 0,
			"no car ever stands on the body's own tile (%d frames one did)" % walked["inside"])
	# Turned off this street, or still on it and stopped short. Both are the entry's own answer —
	# *"a car already in the street with no junction left before the body stops behind it"* — and
	# which one a given seed's geometry produces is not a property worth pinning.
	var turned_away := not still_driving_down(blocked, corridor)
	t.check(turned_away or walked["deepest"] < map.grid().rows().start_of(body_at),
			"and it turns off the street or comes to rest short of the body")
	t.check(oncoming_started - oncoming.position.y > Lattices.across().period_px(),
			"while the oncoming lane keeps flowing past it (%.0fpx covered)"
			% (oncoming_started - oncoming.position.y))
	map.clear_day_obstructions()

# ------------------------------------------------------- a body drawn on a car ---
# A body placed on her walk can land on a lane a car already stands in (`Crowd.recycle_cars_on()`,
# told through `EventStreaming.use_body_listener()`). The car is taken out where nobody sees it go;
# one in her view is left where it is, and drives out of the body as a walker walks out of one.

## Three cars on one street, a body told to cover the tile one of them stands on: it is recycled
## when she is far from it and left standing when she is looking at it, and the car on a tile the
## body leaves clear is never touched.
func _test_a_car_a_drawn_body_lands_on_is_recycled_out_of_view(t: TestRunner, crowd: Crowd,
		map: CityMap) -> void:
	var run := a_straight_run(map, Lattices.across().period() + Lattices.game().block())
	t.check(run.x >= 0, "this city has a stretch of ordinary street to land a body on")
	if run.x < 0:
		return
	var corridor := run.x
	var lane: int = CrowdLanes.road_lane(Lattices.up(), 1.0)
	var tile := Tuning.TILE_SIZE
	var covered_along := run.y + 4
	var covered_from := map.grid().rows().start_of(covered_along)
	var covered: Array[Vector2i] = [Vector2i(corridor * Lattices.up().period() + lane, covered_along)]
	var far_from_her := Vector2(CrowdLanes.lane_centre(Lattices.up(), corridor, lane)
			+ 2.0 * Tuning.OUT_OF_SIGHT, covered_from)
	var checks := {"out of her view": far_from_her, "in her view": Vector2.INF}
	for what: String in checks:
		crowd.start_day(1, _rng(1), Vector2.ZERO)
		crowd.clear()
		var on_it := place_on(crowd, map, CrowdAgent.Kind.CAR, corridor, lane,
				covered_from + 16.0, 1.0)
		var clear_of_it := place_on(crowd, map, CrowdAgent.Kind.CAR, corridor, lane,
				map.grid().rows().start_of(covered_along + 8) + 16.0, 1.0)
		var focus: Vector2 = checks[what]
		crowd.use_focus(FakeCrowdFocus.new(on_it.position if focus == Vector2.INF else focus))
		var was := on_it.position
		var stayed := clear_of_it.position
		crowd.recycle_cars_on(covered)
		t.check(clear_of_it.position == stayed,
				"a car on ground the body leaves clear is not touched (%s)" % what)
		if what == "out of her view":
			t.check(on_it.position.distance_to(was) > float(tile),
					"a car a body lands on is recycled out of her view, to somewhere else")
		else:
			t.check(on_it.position == was,
					"and one she can see is left where it is, to drive out of the body")
	# **The body half of "lane tile or body"**: a car whose centre is on the next tile along, its
	# capsule reaching the middle of the covered one (20px past the middle of the covered tile is
	# 4px into the next), is on the body though the tile under its centre is clear.
	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()
	var half_over := place_on(crowd, map, CrowdAgent.Kind.CAR, corridor, lane,
			covered_from + 36.0, 1.0)
	crowd.use_focus(FakeCrowdFocus.new(far_from_her))
	var half_over_was := half_over.position
	t.check(not covered.has(map.world_to_tile(half_over.position)),
			"the car's centre is on a tile the body leaves clear")
	crowd.recycle_cars_on(covered)
	t.check(half_over.position.distance_to(half_over_was) > float(tile),
			"a car whose centre is on the next tile but whose body covers the covered one is recycled")
	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()
	var walker := place_on(crowd, map, CrowdAgent.Kind.WALKER, corridor, 0,
			covered_from + 16.0, 1.0)
	crowd.use_focus(FakeCrowdFocus.new(far_from_her))
	var stood := walker.position
	var sidewalk: Array[Vector2i] = [map.world_to_tile(walker.position)]
	crowd.recycle_cars_on(sidewalk)
	t.check(walker.position == stood, "a walker is never recycled: it walks out of a body itself")
	map.clear_day_obstructions()

# ------------------------------------------------------------ a precinct ---
# A precinct is one footway six lanes wide. A body in one of its lanes is stepped round, and
# whatever leaves a walker no way past is a wall it turns round in front of, as on any other street,
# instead of slowing to a stop with the walkers behind it queueing. *(PLAYTEST-143 statement 5, and
# velvet-marten #696: "people still pile up in the pedestrian zone instead of turning around at
# barriers".)* Six walkers, one per lane, start four tiles short of the first row of bodies and walk
# at it for twenty seconds; `_walk_at_a_precinct_wall` counts three things: walker-frames standing
# inside a body's tile (none, ever), walkers that have turned round or off the street by the end,
# and walker-frames spent between 1.5 tiles short of the first row and the last row of bodies, which
# a queue fills for the whole run and a walker that turns spends a stride in.

## A body across all six lanes of one row.
func _test_a_precinct_blocked_across_its_width_turns_walkers_round(t: TestRunner, crowd: Crowd,
		map: CityMap) -> void:
	var got := _walk_at_a_precinct_wall(t, crowd, map, [[0, 1, 2, 3, 4, 5]], "across its width")
	if got.is_empty():
		return
	var walker: CrowdAgent = got["probe_walker"]
	var wall: int = got["wall"]
	var vertical: bool = got["vertical"]
	var base: int = got["base"]
	var gap := Vector2i(base + 2, wall + 2) if vertical else Vector2i(wall + 2, base + 2)
	t.check(not walker.lane().strategy().cannot_go_on(vertical, gap), "while the ground behind it is open")

## The shape seed 67 day 3 stands in its east-west precinct and seed 24757 day 5 repeats, with the
## seal's lanes stood in by bodies here: three neighbouring rows, none of them full, that no lane runs
## through. Row 0 takes lanes 0, 1, 4 and 5 (a soft seal on a real day), then a construction band over
## lanes 1 to 3, then café tables over lanes 4 and 5. A walker in lane 2 or 3 passes row 0 and meets
## the band; lanes 0, 4 and 5 beyond are open but are not reached from it. With the wall decided one
## row at a time the walkers stood at row 0, since no row was full and the sidestep had no better
## lane to go to.
func _test_partial_bodies_in_neighbouring_rows_wall_a_precinct(t: TestRunner, crowd: Crowd,
		map: CityMap) -> void:
	_walk_at_a_precinct_wall(t, crowd, map,
			[[0, 1, 4, 5], [1, 2, 3], [4, 5]], "of staggered partial rows")

## Walls a precinct with `rows` (the lanes taken in the rows `wall`, `wall + 1`, ...), walks six
## walkers at it and checks that they turn round. Returns the site and a walker, or an empty
## dictionary when this city has no precinct with the room to do it in.
func _walk_at_a_precinct_wall(t: TestRunner, crowd: Crowd, map: CityMap, rows: Array,
		label: String) -> Dictionary:
	var span := Vector4i(-1, -1, -1, -1)
	for candidate in map.precinct_stretches():
		span = candidate
		break
	t.check(span.x >= 0, "this city has a precinct to wall off")
	if span.x < 0:
		return {}
	var vertical := span.x == 1
	var corridor := span.y
	var street := Lattices.game().streets(vertical)
	var cross := Lattices.game().cross_streets(vertical)
	var base := street.start_of(corridor)
	var along_axis := map.grid().axis(vertical)
	# A wall mid-block, with five tiles of plain street (no junction band) short of it to walk.
	var wall := -1
	for along in range(cross.start_of(span.z) + 12, cross.start_of(span.w + 1)):
		var clear := true
		for i in range(1, 6):
			var tile := Vector2i(base + 2, along - i) if vertical else Vector2i(along - i, base + 2)
			if cross.offset_at(along - i) >= 0 or not map.is_street(tile):
				clear = false
				break
		if clear:
			wall = along
			break
	t.check(wall > 0, "the precinct has five tiles of plain street to walk at a wall")
	if wall < 0:
		return {}
	var lanes: Array[int] = street.every_lane()
	var taken: Array[Vector2i] = []
	for i in rows.size():
		for lane: int in rows[i]:
			taken.append(Vector2i(base + lane, wall + i) if vertical \
					else Vector2i(wall + i, base + lane))
	map.obstruct_tiles(1, taken)
	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()

	var walkers: Array[CrowdAgent] = []
	for lane in lanes:
		walkers.append(place_on(crowd, map, CrowdAgent.Kind.WALKER, corridor, lane,
				along_axis.start_of(wall - 4), 1.0, vertical, lanes))
	var last_lane: int = rows[rows.size() - 1][0]
	var probe := Vector2i(base + last_lane, wall + rows.size() - 1) if vertical \
			else Vector2i(wall + rows.size() - 1, base + last_lane)
	t.check(walkers[0].lane().strategy().cannot_go_on(vertical, probe),
			"a body %s is a wall to a walker on a precinct" % label)

	var edge := Vector2i(base + rows[0][0], wall) if vertical else Vector2i(wall, base + rows[0][0])
	t.check(walkers[0].lane().strategy().cannot_go_on(vertical, edge),
			"and so is the first body's own edge lane, asked from the walker at the start")
	var at := map.tile_to_world(probe)
	var first_px := along_axis.start_of(wall) - 1.5 * Tuning.TILE_SIZE
	var last_px := along_axis.start_of(wall + rows.size())
	var standing := 0
	var inside := 0
	var turned := 0
	crowd.use_focus(FakeCrowdFocus.new(at))
	for frame in int(round(20.0 / STEP)):
		crowd.step(STEP)
		for walker in walkers:
			if walker.travelling_vertically() == vertical:
				var along := walker.position.y if vertical else walker.position.x
				if along > first_px and along < last_px:
					standing += 1
			if map.is_obstructed(map.world_to_tile(walker.position)):
				inside += 1
	for walker in walkers:
		if walker.travelling_vertically() != vertical \
				or walker.heading().dot(Vector2.DOWN if vertical else Vector2.RIGHT) < 0.0:
			turned += 1
	t.check(inside == 0, "nobody walks into a body %s (%d frames somebody did)" % [label, inside])
	t.check(turned == walkers.size(),
			"every walker has turned round or off the street (%d of %d)" % [turned, walkers.size()])
	# Six walkers over 1200 frames is 7200 walker-frames; a stride is a few dozen of them each.
	t.check(standing < 6 * 150,
			"and they do not stand at it (%d walker-frames in front of it)" % standing)
	map.clear_day_obstructions()
	return {"probe_walker": walkers[0], "wall": wall, "vertical": vertical, "base": base}

# --------------------------------------------------------- a body in pieces ---
# `EventSpawner.footprint_of()` rasterises `BodySpec.pieces()`, laid out through
# `BodyStance.pieces()`, rather than the row's one `shape`. Every row but the crash declares no
# parts, which means one piece at the origin carrying `shape`, and these two tests are the two
# halves of that sentence: nothing moved for the rows that are one piece, and the crash records
# its two cars instead of the street they are lying across.

## A row that is one piece records **exactly** the tiles its own `shape` covers — the tiles it
## recorded before the record learned about pieces.
##
## Asserted against `GroundShape.tiles_under()` directly rather than against a written-down list,
## because the point is that the two agree: a list would pass while both drifted together. Three
## rows of different shapes, so a point body and a band body are both covered.
func _test_a_one_piece_row_records_exactly_the_tiles_its_shape_covers(t: TestRunner, map: CityMap) -> void:
	var run := a_straight_run(map, Lattices.game().block())
	t.check(run.x >= 0, "this city has a straight stretch to site a body on")
	if run.x < 0:
		return
	var at := map.tile_to_world(Vector2i(run.x * Lattices.up().period() + 1, run.y + 3))
	var checked := 0
	for id: String in ["cafe_tables", "construction", "delivery_van"]:
		var def := Shipped.rows().by_id(id)
		if def == null or def.ground_shape() == null or def.obstructs_within() <= 0.0:
			continue
		t.check(def.body().pieces().size() == 1, "'%s' is one piece, so it is this test's business" % id)
		# Where the row's body stands once sited at `at`: the instance the spawner makes puts a
		# stationary, unpinned body on the middle of its pavement band when it is set up.
		var sited := EventInstance.new()
		sited.setup(def, at, PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).on(map))
		var placed := sited.position
		sited.free()
		var axis := BodyStance.of(map, def, at, Vector2.RIGHT).pieces()[0].axis()
		var before := def.ground_shape().tiles_under(map.grid(), placed, axis)
		var after := EventSpawner.footprint_of(BodyStance.of(map, def, at, Vector2.RIGHT))
		before.sort()
		after.sort()
		t.check(not before.is_empty(), "'%s' stands on ground at all (%d tiles)" % [id, before.size()])
		t.check(after == before,
				"'%s' records exactly its own shape's tiles: %d against %d"
				% [id, after.size(), before.size()])
		checked += 1
	t.check(checked == 3, "there were one-piece rows to ask about (%d)" % checked)

## A crash records **its two cars** and not the street they are lying across: the tiles its whole
## 192px band would have taken are a strict superset, and the pavement lanes the picture leaves open
## are in the difference.
##
## Sited by hand on an unheld street rather than by planning a day, and that is the test's own
## finding as much as its rig: on a real day a crash is a hard seal, `SealPlanner.plan_day` marks
## every hard seal's segment in `CityMap.held`, and the record skips a body on held ground
## because the whole street is shut to the crowd already. So this asks the rasterising — the half
## M118 changed — on ground where the answer is not thrown away.
func _test_a_crash_records_its_cars_and_not_the_pavements_beside_them(t: TestRunner, map: CityMap) -> void:
	var run := a_straight_run(map, Lattices.game().block())
	if run.x < 0:
		return
	var def := SealPlanner.sealed_variant(Shipped.rows().by_id("car_accident"), true)
	t.check(def.body().pieces().size() == 2, "a crash is two cars (%d pieces)" % def.body().pieces().size())
	var base := run.x * Lattices.up().period()
	var along := run.y + 3
	# The middle of the carriageway, which is where `SealPlanner._hard_positions` stands the one
	# copy a 96px reach takes to span a 6-tile street.
	var at := Vector2(Lattices.up().middle_px(run.x), map.grid().rows().middle_of(along))
	var axis := BodyStance.of(map, def, at, Vector2.RIGHT).pieces()[0].axis()
	var whole_band := def.ground_shape().tiles_under(map.grid(), at, axis)
	var cars := EventSpawner.footprint_of(BodyStance.of(map, def, at, Vector2.RIGHT))
	t.check(not cars.is_empty(), "the cars stand on ground (%d tiles)" % cars.size())
	t.check(cars.size() < whole_band.size(),
			"the two cars take less ground than the band across the street would (%d of %d tiles)"
			% [cars.size(), whole_band.size()])
	var left_out := 0
	for tile: Vector2i in whole_band:
		if not cars.has(tile):
			left_out += 1
	t.check(left_out > 0, "and the ground between and beside them is open (%d tiles)" % left_out)
	# The pavements the picture shows an onlooker standing on, never the cars: the outermost lane of
	# each footway, which is as far from the carriageway's middle as this street gets.
	for offset: int in [Lattices.up().sidewalk_lanes()[0], Lattices.up().sidewalk_lanes()[3]]:
		var pavement := Vector2i(base + offset, along)
		t.check(not cars.has(pavement),
				"the pavement at offset %d beside the crash carries no body" % offset)
		t.check(whole_band.has(pavement),
				"and the whole-street band it replaces did carry one, so this is a real difference")

## A walker walks past a car accident on the pavement beside it. *(2026-09-19: "they should still
## walk through a car accident since the sidewalk is free there".)* The crash's two cars stand on
## the two carriageway lanes and nothing else, so the road is shut to a car and both footways are
## open — which is the same pair of sentences `_test_a_crash_records_its_cars_and_not_the_pavements_
## beside_them` above asks of the record, asked here of what the crowd does with it.
##
## **The street is deliberately not held here.** On a real day a crash is a hard seal and its
## segment is held as well, which is what turns a car a junction early rather than at the cars
## themselves; what this test is about is the half a walker reads, and the hold has nothing to say
## to a walker.
func _test_a_walker_passes_a_crash_on_its_pavement(t: TestRunner, crowd: Crowd, map: CityMap) -> void:
	var run := a_straight_run(map, Lattices.game().block())
	t.check(run.x >= 0, "this city has a straight stretch to stand a crash in")
	if run.x < 0:
		return
	var corridor := run.x
	var base := corridor * Lattices.up().period()
	var body_at := run.y + 5
	var def := SealPlanner.sealed_variant(Shipped.rows().by_id("car_accident"), true)
	var covered := _stand_a_row(map, def,
			Vector2(Lattices.up().middle_px(corridor), map.grid().rows().middle_of(body_at)))
	var offsets := _offsets_of(covered, base)
	t.check(offsets.size() == Lattices.up().road_lanes().size()
			and offsets.has(Lattices.up().road_lanes()[0])
			and offsets.has(Lattices.up().road_lanes()[1]),
			"a crash's two cars stand on the carriageway and nowhere else (offsets %s)" % [offsets])

	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()
	var walker := place_on(crowd, map, CrowdAgent.Kind.WALKER, corridor, 0,
			map.grid().rows().start_of(run.y) + 4.0, 1.0)
	for offset: int in Lattices.up().sidewalk_lanes():
		t.check(not walker.lane().strategy().cannot_go_on(true, Vector2i(base + offset, body_at)),
				"the pavement beside it stays open to a walker at offset %d" % offset)
	var driver := place_on(crowd, map, CrowdAgent.Kind.CAR, corridor,
			CrowdLanes.road_lane(Lattices.up(), 1.0), map.grid().rows().start_of(run.y), 1.0)
	for offset: int in Lattices.up().road_lanes():
		t.check(driver.lane().strategy().cannot_go_on(true, Vector2i(base + offset, body_at)),
				"and the carriageway under it is shut to a car at offset %d" % offset)
	crowd.clear()
	walker = place_on(crowd, map, CrowdAgent.Kind.WALKER, corridor, 0,
			map.grid().rows().start_of(run.y) + 4.0, 1.0)

	var at := map.tile_to_world(Vector2i(base + 1, body_at))
	var walked := _walk(crowd, map, walker, at, 6.0)
	t.check(walked["inside"] == 0,
			"nobody stands inside one of the cars (%d frames somebody did)" % walked["inside"])
	t.check(walked["deepest"] > map.grid().rows().start_of(body_at + 1),
			"and the walker gets past the crash on its own pavement (reached %.0f, the cars end "
			% walked["deepest"] + "%.0f)" % (map.grid().rows().start_of(body_at + 1)))
	map.clear_day_obstructions()

# ------------------------------------------------- what a body takes of a street ---
# "cars shouldn't avoid it. I noticed cars turning around even though the obstacle is on the
# sidewalk. only things like a fallen tree (which blocks the whole street) should prevent cars from
# entering" (playtest 78, 2026-09-19). A body stands on the tiles whose **middle** it covers, so
# these two are the two ends of that one rule: a body at the kerb, which overhangs the carriageway
# and takes none of it, and a tree across the street, which takes all of it.

## Stands a real row's own body on the street through the same `EventSpawner.footprint_of()`
## a day fills the record with, and gives back the tiles it took. Sited by hand rather than by
## planning a day, so the placement under test is this one and not whatever the seed rolled.
func _stand_a_row(map: CityMap, def: EventDef, at: Vector2) -> Array[Vector2i]:
	var covered := EventSpawner.footprint_of(BodyStance.of(map, def, at, Vector2.RIGHT))
	map.obstruct_tiles(2, covered)
	return covered

## The offsets across a vertical corridor a footprint covers, as a sorted list — what "which lanes
## of the street does this body take" reads as in a failure message.
func _offsets_of(covered: Array[Vector2i], base: int) -> Array:
	var offsets := []
	for tile: Vector2i in covered:
		var offset := tile.x - base
		if offset >= 0 and offset < Lattices.up().width() and not offsets.has(offset):
			offsets.append(offset)
	offsets.sort()
	return offsets

## A van parked on a street running up takes both lanes of its own pavement and no carriageway at all, so
## both lanes keep driving and a car goes past it.
##
## The van is `GroundShape.band(22.0)` and stands on the middle of its 64px pavement (`SidewalkStance`), 16px from
## the line of either lane of it, so its body covers the middles of both tiles and 10px of the pavement are left
## before the road.
func _test_a_row_at_the_kerb_leaves_both_lanes_driving(t: TestRunner, crowd: Crowd, map: CityMap) -> void:
	var run := a_straight_run(map, Lattices.across().period() + Lattices.game().block())
	t.check(run.x >= 0, "this city has a long enough stretch to park a van on")
	if run.x < 0:
		return
	var corridor := run.x
	var base := corridor * Lattices.up().period()
	var body_at := run.y + Lattices.across().period() + 2
	var def := Shipped.rows().by_id("delivery_van")
	t.check(def != null and def.sidewalk_lane() == EventDef.Pavement.PARKED,
			"'delivery_van' is the parked row this test is about")
	var kerb_lane: int = Lattices.up().sidewalk_lanes()[1]
	var covered := _stand_a_row(map, def, Vector2(CrowdLanes.lane_centre(Lattices.up(), corridor, kerb_lane),
			map.grid().rows().middle_of(body_at)))
	var offsets := _offsets_of(covered, base)
	t.check(offsets == [kerb_lane - 1, kerb_lane],
			"a parked van stands on both lanes of its pavement and nothing else (offsets %s)"
			% [offsets])

	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()
	var lane: int = CrowdLanes.road_lane(Lattices.up(), 1.0)
	var driver := place_on(crowd, map, CrowdAgent.Kind.CAR, corridor, lane,
			map.grid().rows().start_of(run.y), 1.0)
	t.check(not driver.lane().strategy().cannot_go_on(true, Vector2i(base + lane, body_at)),
			"and the carriageway beside it is not shut to a car")
	var at := map.tile_to_world(Vector2i(base + lane, body_at))
	var walked := _walk(crowd, map, driver, at, 5.0)
	t.check(walked["deepest"] > map.grid().rows().start_of(body_at + 1),
			"so the car drives straight past it (reached %.0f, the van's tile ends %.0f)"
			% [walked["deepest"], map.grid().rows().start_of(body_at + 1)])
	t.check(still_driving_down(driver, corridor),
			"without turning off the street it was on")
	map.clear_day_obstructions()

## **A van parked on a street running across turns a walker round where she could not get by it**: it stands with 27px
## of its sidewalk free up the screen of it, or what there is, and on today's sidewalk of 64 that is 20px, narrower than
## her 28. Its 44px body stands 20 to 64px into the north sidewalk and over the middle of one tile along, so it covers
## the curb lane's tile (its middle 48px in) and not the houses' (16px in), whose line is inside the strip: that lane is
## shut to the crowd's walkers, the footway is shut, and a walker coming along the houses turns round short of the van
## rather than slipping by behind it. The lane of the sidewalk across the road is not touched. The van is recorded by
## hand as the day records one, its tile and the lane it shuts written out: what puts them there is
## `test_event_spawner_record.gd`'s.
func _test_a_van_on_a_street_across_turns_a_walker_rather_than_letting_it_by(t: TestRunner, crowd: Crowd,
		map: CityMap) -> void:
	var run := a_straight_run(map, Lattices.game().block(), false)
	t.check(run.x >= 0, "this city has a straight stretch of street across the screen to park a van on")
	if run.x < 0:
		return
	var street := Lattices.across()
	var base := run.x * street.period()
	var body_at := run.y + 5
	var shut := ShutLanes.new(map.lattice())
	shut.shut_to_walkers([Vector2i(body_at, base)] as Array[Vector2i])
	map.obstruct_body(1, [Vector2i(body_at, base + 1)] as Array[Vector2i], shut)
	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()
	var walker := place_on(crowd, map, CrowdAgent.Kind.WALKER, run.x, 0, map.grid().columns().start_of(run.y) + 4.0,
			1.0, false)
	t.check(walker.lane().strategy().cannot_go_on(false, Vector2i(body_at, base)),
			"the lane along the houses behind the van is shut to a walker on it")
	t.check(not walker.lane().strategy().cannot_go_on(false, Vector2i(body_at, base + street.sidewalk_lanes()[2])),
			"and the sidewalk across the road is not")
	var middle := map.grid().columns().middle_of(body_at)
	var reach := middle - 22.0
	var furthest := walker.position.x
	crowd.use_focus(FakeCrowdFocus.new(Vector2(middle, walker.position.y)))
	for frame in int(round(8.0 / STEP)):
		crowd.step(STEP)
		furthest = maxf(furthest, walker.position.x)
	t.check(furthest < reach, "the walker turns round short of the van, whose near end is at %.0f: it got to %.0f"
			% [reach, furthest])
	map.clear_day_obstructions()

## **No walker stays on two tiles of sidewalk that two vans three tiles apart shut at both ends** (`CrowdPockets`'s
## walkers' half): two vans parked on the north sidewalk of a street across, as the case above records one, its tile at
## the curb and the houses lane beside it, on the 4th and the 7th tile of the stretch (the first past its junction
## box and two more). The footway between them, two tiles, has no way out and is too short to walk. A morning round it starts nobody there, a walker is not placed there,
## and a walker that stood there before the second van came leaves once she cannot see it, 600px off along the street
## (out of sight, inside the crowd's field), and not while she can. Vans six tiles apart leave a stretch of five, which
## is walked: a walker is placed there and stays.
func _test_no_walker_stays_between_two_vans_three_tiles_apart(t: TestRunner, crowd: Crowd, map: CityMap) -> void:
	var run := a_straight_run(map, Lattices.game().block(), false)
	if run.x < 0:
		return
	var base := run.x * Lattices.across().period()
	var first := run.y + 3
	t.check(map.lattice().junction_at(Vector2i(first, base)).x < 0
			and map.lattice().junction_at(Vector2i(first + 6, base)).x < 0,
			"the stretch's 4th to 10th tiles are street between two junctions")
	var columns := map.grid().columns()
	var between := Vector2(columns.start_of(first + 1) + 4.0, 0.0)
	for gap: int in [3, 6]:
		# The walker who was there before the second van came.
		crowd.start_day(1, _rng(1), between)
		crowd.clear()
		var before := place_on(crowd, map, CrowdAgent.Kind.WALKER, run.x, 0, between.x, 1.0, false)
		between.y = before.position.y
		for along: int in [first, first + gap]:
			var shut := ShutLanes.new(map.lattice())
			shut.shut_to_walkers([Vector2i(along, base)] as Array[Vector2i])
			map.obstruct_body(along, [Vector2i(along, base + 1)] as Array[Vector2i], shut)
		var pocket := gap == 3
		crowd.use_focus(FakeCrowdFocus.new(between))
		var stayed := true
		for frame in 30:
			crowd.step(STEP)
			stayed = stayed and before.position.x < columns.start_of(first + gap) and before.position.x >= columns.start_of(first + 1)
		t.check(stayed, "vans %d tiles apart: a walker between them is not taken away where she can see it" % gap)
		crowd.use_focus(FakeCrowdFocus.new(between + Vector2(600.0, 0.0)))
		var left := false
		for frame in 30:
			crowd.step(STEP)
			left = left or before.position.x < columns.start_of(first + 1) or before.position.x >= columns.start_of(first + gap) \
					or absf(before.position.y - between.y) > 64.0
		t.check(left == pocket, "vans %d tiles apart: the walker between them %s once she cannot see it"
				% [gap, "leaves" if pocket else "stays"])
		var placed := crowd.add_recipe_actor("between", CrowdAgent.Kind.WALKER, between, Vector2.RIGHT, 60.0, 7)
		t.check((placed["error"] == "placement is in a closed pocket") == pocket,
				"vans %d tiles apart: a walker %s placed between them: %s" % [gap, "is not" if pocket else "is", placed["error"]])
		# The morning, round the stretch.
		var started := 0
		for day in range(1, 7):
			crowd.start_day(day, _rng(day), between)
			for agent in crowd.agents():
				var tile := map.world_to_tile(agent.position)
				if tile.x > first and tile.x < first + 3 and (tile.y == base or tile.y == base + 1):
					started += 1
		t.check((started == 0) == pocket, "vans %d tiles apart: six mornings round them start %d walkers on the two tiles past the first"
				% [gap, started])
		map.clear_day_obstructions()

## A fallen tree lies across the whole street — both pavements and both lanes — so a car still turns
## away from it at the last junction. The turn-at-the-junction is a car's only answer: it cannot
## turn round against a barrier, and a car stopped nose to one holds the junction behind it.
func _test_a_row_across_the_whole_street_still_turns_a_car(t: TestRunner, crowd: Crowd, map: CityMap) -> void:
	var run := a_straight_run(map, Lattices.across().period() + Lattices.game().block())
	if run.x < 0:
		return
	var corridor := run.x
	var base := corridor * Lattices.up().period()
	var body_at := run.y + Lattices.across().period() + 2
	var def := SealPlanner.sealed_variant(Shipped.rows().by_id("fallen_tree"), true)
	# The middle of the street, which is where `SealPlanner._hard_positions` stands the one copy a
	# 96px reach takes to span a 6-tile street.
	var covered := _stand_a_row(map, def,
			Vector2(Lattices.up().middle_px(corridor), map.grid().rows().middle_of(body_at)))
	var offsets := _offsets_of(covered, base)
	t.check(offsets.size() == Lattices.up().width(),
			"a fallen tree takes every lane of the street, kerb to kerb (offsets %s)" % [offsets])

	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()
	var lane: int = CrowdLanes.road_lane(Lattices.up(), 1.0)
	var driver := place_on(crowd, map, CrowdAgent.Kind.CAR, corridor, lane,
			map.grid().rows().start_of(run.y), 1.0)
	t.check(driver.lane().strategy().cannot_go_on(true, Vector2i(base + lane, body_at)),
			"and it is a wall to a car on the lane under it")
	var at := map.tile_to_world(Vector2i(base + lane, body_at))
	var walked := _walk(crowd, map, driver, at, 10.0)
	t.check(walked["inside"] == 0,
			"no car ever stands on the tree's own tile (%d frames one did)" % walked["inside"])
	# Turned off this street, or still on it and stopped short — the same two answers a body in a
	# lane already has, and which one a seed's geometry produces is not worth pinning.
	var turned_away := not still_driving_down(driver, corridor)
	t.check(turned_away or walked["deepest"] < map.grid().rows().start_of(body_at),
			"and it turns off the street or comes to rest short of the tree")
	map.clear_day_obstructions()

func _rng(day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("crowd-bodies:%d:%d" % [SEED, day])
	return rng
