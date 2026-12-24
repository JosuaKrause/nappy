extends "res://tests/crowd_street_rig.gd"
## **The crowd on the streets the player chose** (`Lattices.the_players_streets()`), whose tiles across a street are 36
## to 48px where a block's are 32: each check is of a place along or across a street that is wrong where a tile is
## taken for 32px, and the last is of a whole crowd that walks and drives there for a minute. The pair of cars turning
## round before a shut junction is driven on today's streets too, since what holds them is the same on both.
##
## **It combines the crowd with the streets it goes on** (`Crowd`, `CrowdAgent`, `CrowdField`, `CrowdLanes`,
## `WalkerDoorHold` over a `StreetMap`), since what it asks is whether the one stands where the other is, which no
## part can answer alone.
##
## **Every place is written out**, from this. A street up the screen starts every 608px, at 0: its curbs are 80 and
## 208px in, its cars go down at 112 and up at 176, its walkers go at 12, 68, 220 and 276, and it ends at 288. A street
## across starts every 560px: curbs at 72 and 168, cars west at 96 and east at 144, walkers at 10, 62, 178 and 230, and
## it ends at 240. The ground is the junction of the third street up, 1216 to 1504, and the fourth across, 1680 to 1920,
## and the blocks round it. The street up is tiles 34 to 40, which start at 1216, 1256, 1296, 1340, 1380, 1424 and
## 1464; the street across is tiles 48 to 53, which start at 1680, 1716, 1752, 1800, 1848 and 1884. The block above the
## junction starts with tile 38 at 1360, the one to its right with tile 41 at 1504.

const UP_PERIOD := 608.0
const ACROSS_PERIOD := 560.0
const UP_CARS: Array[float] = [112.0, 176.0]
const ACROSS_CARS: Array[float] = [96.0, 144.0]
const UP_WALKERS: Array[float] = [12.0, 68.0, 220.0, 276.0]
const ACROSS_WALKERS: Array[float] = [10.0, 62.0, 178.0, 230.0]
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_test_an_agent_is_placed_in_the_lane_it_stands_in(t)
	_test_a_morning_of_even_walkers_stands_on_its_lanes(t)
	_test_a_precincts_walkers_go_down_the_middle_of_its_tiles(t)
	_test_a_walker_comes_back_in_on_a_lane_that_goes_on(t)
	_test_a_walker_leaves_a_precinct_by_a_sidewalk(t)
	_test_a_step_aside_at_a_precincts_end_keeps_off_the_road(t)
	_test_a_walker_goes_round_a_body_at_a_precincts_end(t)
	_test_a_car_comes_in_at_a_stretchs_ends(t)
	_test_a_walker_steps_aside_as_far_as_the_curb(t)
	_test_a_walker_steps_round_on_the_side_with_room(t)
	_test_a_walker_is_held_in_its_tile_beside_a_body(t)
	_test_a_walker_turns_round_where_a_van_leaves_her_no_way_by(t)
	await _test_she_never_pushes_a_walker_into_the_strip_beside_a_van(t)
	await _test_a_walker_she_pushes_in_the_strip_stops_at_the_wall(t)
	_test_a_car_pushed_back_stops_at_what_is_behind_it(t)
	_test_a_car_is_in_a_box_from_its_first_px_to_its_last(t)
	_test_a_hut_is_in_front_of_both_lanes_of_its_sidewalk(t)
	_test_a_boom_stops_both_lanes_of_its_road(t)
	_test_a_car_turns_round_short_of_a_shut_road(t)
	_test_a_car_turns_into_each_arm_and_round(t)
	_test_a_car_turns_away_from_a_precinct_past_the_junction(t)
	_test_two_cars_turning_round_before_a_shut_junction_do_not_hold_each_other(t)
	_test_a_walker_turns_by_what_stands_where_it_lands(t)
	_test_a_walker_turns_the_corner_before_a_shut_sidewalk(t)
	_test_a_walker_that_turns_lands_on_a_sidewalk(t)
	_test_a_crowd_goes_about_for_a_minute(t)

static func _map(precincts: Array[Vector4i] = []) -> CityMap:
	return StreetMap.full(5, precincts, Lattices.the_players_streets())

static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

static func _into_its_street(at: Vector2, vertical: bool) -> float:
	return fposmod(at.x, UP_PERIOD) if vertical else fposmod(at.y, ACROSS_PERIOD)

static func _on_one_of(lines: Array[float], at: float) -> bool:
	return lines.any(func(line: float) -> bool: return absf(line - at) < 0.5)

# ---------------------------------------------------------------- placing ---

## Placed on the line of every lane of both directions, in mid-block and in a junction box, an agent is taken, in the
## street it stands in.
func _test_an_agent_is_placed_in_the_lane_it_stands_in(t: TestRunner) -> void:
	var map := _map()
	var crowd := a_crowd(t, map)
	for vertical: bool in [true, false]:
		for walks: bool in [true, false]:
			var lines := (UP_WALKERS if vertical else ACROSS_WALKERS) if walks else (UP_CARS if vertical else ACROSS_CARS)
			for i in lines.size():
				# The lane the car drives in: down and west on the side of the street its axis starts from.
				var way := (Vector2.DOWN if i == 0 else Vector2.UP) if vertical else (Vector2.LEFT if i == 0 else Vector2.RIGHT)
				var at := Vector2(1216.0 + lines[i], 1520.0) if vertical else Vector2(1650.0, 1680.0 + lines[i])
				var placed := crowd.add_recipe_actor("%s %s %d" % [vertical, walks, i],
						CrowdAgent.Kind.WALKER if walks else CrowdAgent.Kind.CAR, at, way, 60.0 if walks else 130.0, 1)
				t.check(placed["error"] == "", "somebody is placed at %s: %s" % [at, placed["error"]])
				if placed["error"] == "":
					var lane: LaneMover.Lane = (placed["actor"] as CrowdAgent).lane()
					t.check(lane.corridor_index() == (2 if vertical else 3), "and is in the street that is there")
	free_crowd(crowd)
	# The fourth street up is a precinct for the two blocks from 1360 to 2240px down and over to the road of the street
	# across at 2312, its middle 1968px across: two rows and the sidewalk of that street short of the road, at 2192,
	# there is no room left to step over from the middle, so nobody going out is put down there, and a row further
	# back, at 2160, somebody is.
	crowd = a_crowd(t, _map([Vector4i(1, 3, 2, 3)]))
	var placed := crowd.add_recipe_actor("too late", CrowdAgent.Kind.WALKER, Vector2(1968.0, 2192.0), Vector2.DOWN, 60.0, 1)
	t.check(placed["error"] != "", "nobody is put down in the middle of a precinct's last rows on the way out")
	placed = crowd.add_recipe_actor("out", CrowdAgent.Kind.WALKER, Vector2(1968.0, 2160.0), Vector2.DOWN, 60.0, 1)
	t.check(placed["error"] == "", "somebody is put down with room to step over: %s" % placed["error"])
	if placed["error"] == "":
		var walker: CrowdAgent = placed["actor"]
		crowd.use_focus(FakeCrowdFocus.new(walker.position))
		for frame in roundi(4.0 / STEP):
			crowd.step(STEP)
			if walker.position.y >= 2312.0 or walker.heading() != Vector2.DOWN:
				break
		t.check(walker.position.y >= 2312.0 and _on_one_of(UP_WALKERS, _into_its_street(walker.position, true)),
				"and walks out of it by a sidewalk's lane: at %s" % walker.position)
	free_crowd(crowd)
	# Going in, the last of its rows is as good as any: he goes straight on.
	crowd = a_crowd(t, _map([Vector4i(1, 3, 2, 3)]))
	placed = crowd.add_recipe_actor("in", CrowdAgent.Kind.WALKER, Vector2(1968.0, 2192.0), Vector2.UP, 60.0, 1)
	t.check(placed["error"] == "", "somebody is put down in the middle of its last rows on the way in: %s" % placed["error"])
	if placed["error"] == "":
		var walker: CrowdAgent = placed["actor"]
		crowd.use_focus(FakeCrowdFocus.new(walker.position))
		for frame in 30:
			crowd.step(STEP)
		t.check(absf(walker.position.x - 1968.0) < 0.5, "and walks up the middle of it: at %s" % walker.position)
		# The whole street is his to step aside on, so he steps the whole way.
		walker.step_aside(Vector2.RIGHT, Tuning.BUMP_STEP_ASIDE, 1.0)
		var furthest := _furthest(crowd, walker, Vector2.RIGHT, 0.5)
		t.check(absf(furthest - 2000.0) < 1.0, "and steps aside to 2000: to %.1f" % furthest)
	free_crowd(crowd)

## **A walker put back into the crowd over a precinct's end, on the way out, has a lane that goes on.** The third street
## up is a precinct down to the road at 1752. The field ends there, so whoever leaves it up the precinct comes back in
## on the 420px above it: in the four rows from 1616 on in the sidewalks' lanes alone, and further up in the middle ones
## too.
func _test_a_walker_comes_back_in_on_a_lane_that_goes_on(t: TestRunner) -> void:
	var map := _map([Vector4i(1, 2, 1, 2)])
	var field := CrowdField.new(map, Vector2(1360.0, 1752.0 + Tuning.CROWD_FIELD_RADIUS))
	var by_the_end := 0
	var further_up := 0
	var astray: Array[Vector2] = []
	for seed_value in 400:
		var walker := CrowdAgent.new()
		walker.setup(CrowdAgent.Kind.WALKER, map, field, seed_value, 0.0)
		walker.lane().be_placed_at(Vector2(1360.0, 1740.0))
		walker.lane().be_recycled()
		if walker.heading() == Vector2.DOWN and walker.lane().corridor_index() == 2 and walker.position.y < 1752.0:
			var in_the_middle := walker.position.x > 1296.0 and walker.position.x < 1424.0
			if walker.position.y < 1616.0:
				further_up += int(in_the_middle)
			else:
				by_the_end += 1
				if in_the_middle:
					astray.append(walker.position)
		walker.free()
	t.check(by_the_end > 0 and further_up > 0, "fixture: walkers come back in by the end (%d) and in the middle further up (%d)"
			% [by_the_end, further_up])
	t.check(astray.is_empty(), "nobody comes back in in the middle of the last rows on the way out: %s" % [astray])

## Walkers spread evenly stand in every lane of both sidewalks of both directions, in the middle of a block's tiles.
func _test_a_morning_of_even_walkers_stands_on_its_lanes(t: TestRunner) -> void:
	var crowd := a_crowd(t, _map())
	crowd.start_day(1, _rng(1), Vector2(2700, 2500), true, false, true)
	var lanes := {true: {}, false: {}}
	var astray: Array[Vector2] = []
	var first := {true: INF, false: INF}
	var last := {true: -INF, false: -INF}
	for agent in crowd.agents():
		if agent.is_car():
			continue
		var vertical := agent.travelling_vertically()
		var along := agent.position.y if vertical else agent.position.x
		first[vertical] = minf(first[vertical], along)
		last[vertical] = maxf(last[vertical], along)
		lanes[vertical][_into_its_street(agent.position, vertical)] = true
		var into_the_block := fposmod(agent.position.y, ACROSS_PERIOD) - 240.0 if vertical \
				else fposmod(agent.position.x, UP_PERIOD) - 288.0
		if into_the_block < 0.0 or absf(fposmod(into_the_block, 32.0) - 16.0) > 0.01:
			astray.append(agent.position)
	for vertical: bool in [true, false]:
		var found: Array = (lanes[vertical] as Dictionary).keys()
		found.sort()
		t.check(found == ((UP_WALKERS if vertical else ACROSS_WALKERS) as Array),
				"walkers stand in every sidewalk lane of the streets %s: %s" % ["up" if vertical else "across", found])
	t.check(astray.is_empty(), "each in the middle of a tile of a block: %s" % [astray.slice(0, 4)])
	# The field reaches 800px each way: from 1700 to 3300 down and from 1900 to 3500 across.
	t.check(first == {true: 1936.0, false: 2128.0} and last == {true: 3280.0, false: 3472.0},
			"from the first whole tile of a block in the field to the last: %s to %s" % [first, last])
	free_crowd(crowd)
	# Where the field's edge is the first px of a block's tile, 2512 down, that tile is whole and its walkers are the
	# first: the second tile of the block below the fifth street across, at 2528.
	crowd = a_crowd(t, _map())
	crowd.start_day(1, _rng(1), Vector2(2700, 3312), true, false, true)
	var nearest := INF
	for agent in crowd.agents():
		if not agent.is_car() and agent.travelling_vertically():
			nearest = minf(nearest, agent.position.y)
	t.check(nearest == 2528.0, "from the tile that starts at the field's edge: %.0f" % nearest)
	free_crowd(crowd)

## A precinct is one footway, and its walkers go down the middle of each of its tiles.
func _test_a_precincts_walkers_go_down_the_middle_of_its_tiles(t: TestRunner) -> void:
	for row: Array in [[true, [20.0, 60.0, 102.0, 144.0, 186.0, 228.0, 268.0]], [false, [18.0, 54.0, 96.0, 144.0, 186.0, 222.0]]]:
		var street := Lattices.the_players_streets().streets(row[0])
		var lines: Array = []
		for lane in street.every_lane():
			lines.append(CrowdLanes.walker_lane_centre(street, 2, lane, street.every_lane()) - (1216.0 if row[0] else 1120.0))
		t.check(lines == row[1], "a precinct's walkers go at %s, not %s" % [row[1], lines])

## **A walker leaves a precinct by a sidewalk, whichever lane he walks down it**: the third street up is a precinct for
## its second and third blocks, down to the road of the street across at 1752, and the fourth street across for the two
## blocks left of the junction, over to the road of the street up at 1296. From every lane 200px short of the end, a
## walker who goes straight on is never on the road, never goes sideways faster than he steers, and is on the line of
## the nearest sidewalk lane from the end on: from the middle lanes the one along the curb.
func _test_a_walker_leaves_a_precinct_by_a_sidewalk(t: TestRunner) -> void:
	for row: Array in [[Vector4i(1, 2, 1, 2), true, 1216.0, 1752.0, [20.0, 60.0, 102.0, 144.0, 186.0, 228.0, 268.0],
				[12.0, 68.0, 68.0, 68.0, 220.0, 220.0, 276.0]],
			[Vector4i(0, 3, 0, 1), false, 1680.0, 1296.0, [18.0, 54.0, 96.0, 144.0, 186.0, 222.0],
			[10.0, 62.0, 62.0, 178.0, 178.0, 230.0]]]:
		var map := _map([row[0]])
		var vertical: bool = row[1]
		var way := Vector2.DOWN if vertical else Vector2.RIGHT
		var lanes: Array = row[4]
		for nth in lanes.size():
			var lane: float = lanes[nth]
			var line: float = (row[5] as Array)[nth]
			var went_on := 0
			var wrong: Array[String] = []
			for seed_value in 4:
				var crowd := a_crowd(t, map)
				var start := float(row[3]) - 200.0
				var at := Vector2(float(row[2]) + lane, start) if vertical else Vector2(start, float(row[2]) + lane)
				var walker := an_actor(crowd, CrowdAgent.Kind.WALKER, at, way, Tuning.PEDESTRIAN_SPEED.y, seed_value)
				crowd.use_focus(FakeCrowdFocus.new(at))
				var path: Array[Vector2] = [at]
				for frame in roundi(6.0 / STEP):
					crowd.step(STEP)
					if walker.heading() != way:
						break
					path.append(walker.position)
				free_crowd(crowd)
				if path.size() <= roundi(6.0 / STEP):
					continue
				went_on += 1
				for i in range(1, path.size()):
					var into := _into_its_street(path[i], vertical)
					var sideways := absf(into - _into_its_street(path[i - 1], vertical))
					if map.tile_type_at_world(path[i]) == GameEnums.TileType.ROAD or sideways > LaneMover.STEER_SPEED * STEP + 0.01:
						wrong.append("%.1f to %s" % [sideways, path[i]])
					if path[i].dot(way) > float(row[3]) and absf(into - line) > 0.5:
						wrong.append("off its lane at %.1f, %s" % [into, path[i]])
			t.check(went_on >= 1, "fixture: some of the walkers of the lane at %.0f go straight on (%d)" % [lane, went_on])
			t.check(wrong.is_empty(), "walking %s down the lane at %.0f, whoever goes on leaves by the sidewalk lane at %.0f: %d times not, %s"
					% [way, lane, line, wrong.size(), wrong.slice(0, 3)])

## A walker of the lane along the curb who is stepped aside toward the middle of the paving 60px short of its end stays
## off the road past it: he stops at the curb's line, 1296 on the third street up.
func _test_a_step_aside_at_a_precincts_end_keeps_off_the_road(t: TestRunner) -> void:
	# 60px short of the end he is asked within the sidestep's length; 150px short he is on his way aside when the end comes.
	for short: float in [60.0, 150.0]:
		var crowd := a_crowd(t, _map([Vector4i(1, 2, 1, 2)]))
		var walker := an_actor(crowd, CrowdAgent.Kind.WALKER, Vector2(1276.0, 1752.0 - short), Vector2.DOWN, 60.0, 1)
		crowd.use_focus(FakeCrowdFocus.new(walker.position))
		walker.step_aside(Vector2.RIGHT, Tuning.BUMP_STEP_ASIDE, 4.0)
		var furthest := 0.0
		for frame in roundi(4.0 / STEP):
			crowd.step(STEP)
			if walker.heading() != Vector2.DOWN:
				break
			if walker.position.y >= 1752.0:
				furthest = maxf(furthest, walker.position.x)
		t.check(furthest > 1284.0 and furthest <= 1297.0, "stepped aside %.0fpx short of the end, he passes it at the curb: at %.1f"
				% [short, furthest])
		free_crowd(crowd)

## A body over both lanes of the sidewalk at a precinct's end leaves its middle open: a walker of the lane along the curb
## goes round it, is never on the road and is on a sidewalk's lane past the end. It stands on the last row of the
## precinct's last block, or on the last two rows of all, 1680 to 1752, with the road right behind it: there the middle is
## no way round, since it has no paving left to step back on, and he goes over to the other sidewalk.
func _test_a_walker_goes_round_a_body_at_a_precincts_end(t: TestRunner) -> void:
	for rows: Array in [[47], [48, 49]]:
		var bodies: Array[Vector2i] = []
		for row: int in rows:
			bodies.append_array([Vector2i(34, row), Vector2i(35, row)])
		var went_on := 0
		for seed_value in 4:
			var map := _map([Vector4i(1, 2, 1, 2)])
			map.obstruct_tiles(1, bodies)
			var crowd := a_crowd(t, map)
			var walker := an_actor(crowd, CrowdAgent.Kind.WALKER, Vector2(1276.0, 1500.0), Vector2.DOWN, 60.0, seed_value)
			crowd.use_focus(FakeCrowdFocus.new(walker.position))
			var on_the_road := 0
			for frame in roundi(7.0 / STEP):
				crowd.step(STEP)
				on_the_road += int(map.tile_type_at_world(walker.position) == GameEnums.TileType.ROAD)
				if walker.heading() != Vector2.DOWN:
					break
			t.check(on_the_road == 0, "going round a body on the rows %s he keeps off the road: on it %d frames" % [rows, on_the_road])
			if walker.heading() != Vector2.DOWN:
				t.check(walker.travelling_vertically() == false, "he goes on or turns the corner, and not back: %s" % walker.heading())
			else:
				went_on += 1
				t.check(walker.position.y > 1752.0 and _on_one_of(UP_WALKERS, _into_its_street(walker.position, true)), "he goes on in a sidewalk's lane: at %s" % walker.position)
			free_crowd(crowd)
		t.check(went_on >= 1, "fixture: some go on past a body on the rows %s (%d)" % [rows, went_on])

## On a map that shows the block of the third street up and nothing else, a car comes in at its two ends, in the middle
## of the last row of each and in the lane that leads in, but not at one she can see: `Tuning.OUT_OF_SIGHT` and half a car
## or less from where she is.
func _test_a_car_comes_in_at_a_stretchs_ends(t: TestRunner) -> void:
	var map := _map()
	var types: Dictionary[Vector2i, GameEnums.TileType] = {}
	for row in range(38, 48):
		for column in range(34, 41):
			types[Vector2i(column, row)] = map.tile_at(Vector2i(column, row))
	map.begin_stretch()
	for tile in types:
		map.add_stretch_tile(tile, types[tile])
	map.show_stretch()
	# The north end is the middle of the street, 1360, at 1376. A car is out of sight beyond `Tuning.OUT_OF_SIGHT` and half
	# its length, which is more heading across the screen than up it: 10px past the longer from the first place, and 10
	# short of the shorter from the second.
	var out_of_sight := Tuning.OUT_OF_SIGHT
	for row: Array in [[1376.0 - out_of_sight - TheCar.half_length(Vector2.RIGHT) - 10.0, true],
			[1376.0 - out_of_sight - TheCar.half_length(Vector2.DOWN) + 10.0, false]]:
		var field := CrowdField.new(map, Vector2.ZERO)
		field.use_stretch()
		field.centre_on(Vector2(1360.0, row[0]))
		var came_in := {}
		for i in 24:
			var car := CrowdAgent.new()
			car.setup(CrowdAgent.Kind.CAR, map, field, i, 0.0)
			car.lane().be_recycled()
			came_in[car.position] = true
			car.free()
		t.check(came_in.has(Vector2(1392.0, 1664.0)), "a car comes in at the south end, in the lane up: %s" % [came_in.keys()])
		t.check(came_in.has(Vector2(1328.0, 1376.0)) == row[1], "and at the north end, in the lane down, %s where she is at %.0f: %s"
				% ["it does" if row[1] else "it does not", row[0], came_in.keys()])

# ---------------------------------------------------------------- held in a place ---

## The furthest `agent` comes the way `toward`, in px along it, over `seconds` of the crowd's ticks.
func _furthest(crowd: Crowd, agent: CrowdAgent, toward: Vector2, seconds: float) -> float:
	crowd.use_focus(FakeCrowdFocus.new(agent.position))
	var furthest := agent.position.dot(toward)
	for frame in roundi(seconds / STEP):
		crowd.step(STEP)
		furthest = maxf(furthest, agent.position.dot(toward))
	return furthest

## A walker in the lane at the curb that steps aside toward the road has the rest of its own sidewalk to step into, and
## stops at the curb: 12px from its lane on the street up and 10 on the street across, where 32 were asked for.
func _test_a_walker_steps_aside_as_far_as_the_curb(t: TestRunner) -> void:
	for row: Array in [[Vector2(1284, 1400), Vector2.DOWN, Vector2.RIGHT, 1296.0], [Vector2(1436, 1400), Vector2.DOWN, Vector2.LEFT, -1424.0],
			[Vector2(1540, 1742), Vector2.RIGHT, Vector2.DOWN, 1752.0], [Vector2(1540, 1858), Vector2.RIGHT, Vector2.UP, -1848.0]]:
		var crowd := a_crowd(t, _map())
		var walker := an_actor(crowd, CrowdAgent.Kind.WALKER, row[0], row[1], 60.0)
		walker.step_aside(row[2], Tuning.BUMP_STEP_ASIDE, 1.0)
		var furthest := _furthest(crowd, walker, row[2], 1.0)
		t.check(absf(furthest - float(row[3])) <= 1.0, "a walker at %s steps %s up to the curb at %.0f: to %.1f"
				% [row[0], row[2], absf(row[3]), absf(furthest)])
		free_crowd(crowd)

## **A walker something pushes back along his line steps round it on the side with room**: with 18px of his sidewalk on
## the side he leans to, less than half of his lane's 40px tile, he takes the other.
func _test_a_walker_steps_round_on_the_side_with_room(t: TestRunner) -> void:
	var map := _map()
	var crowd := a_crowd(t, map)
	var walker := an_actor(crowd, CrowdAgent.Kind.WALKER, Vector2(1228, 1400), Vector2.DOWN, 60.0)
	walker.lane().be_placed_at(Vector2(1234, 1400))
	var stands := MoveProposal.new()
	stands.use_body_radius(EventInstance.FIGURE_RADIUS)
	stands.be_walked_round(true)
	map.list_move(stands, Vector2(1238, 1412))
	var furthest := _furthest(crowd, walker, Vector2.RIGHT, 0.5)
	t.check(furthest > 1256.0, "he steps to the side of the road: to %.1f" % furthest)
	map.unlist_move(stands)
	free_crowd(crowd)

## A walker beside a body on the next tile of its sidewalk that steps aside toward it stops at the edge of its own tile,
## and stays there, held a px short of it on a tile of any width: the first row's tile is 40px wide.
func _test_a_walker_is_held_in_its_tile_beside_a_body(t: TestRunner) -> void:
	for row: Array in [[Vector2(1228, 1521), Vector2.DOWN, Vector2.RIGHT, Vector2i(35, 43), 1256.0],
			[Vector2(1492, 1521), Vector2.DOWN, Vector2.LEFT, Vector2i(39, 43), -1464.0],
			[Vector2(1569, 1690), Vector2.RIGHT, Vector2.DOWN, Vector2i(43, 49), 1716.0],
			[Vector2(1569, 1910), Vector2.RIGHT, Vector2.UP, Vector2i(43, 52), -1884.0]]:
		var map := _map()
		map.obstruct_tiles(1, [row[3]] as Array[Vector2i])
		var crowd := a_crowd(t, map)
		var walker := an_actor(crowd, CrowdAgent.Kind.WALKER, row[0], row[1], Tuning.PEDESTRIAN_SPEED.x)
		# Aside for a second and watched for 0.6 of it, so nothing it does after it steps back is read.
		walker.step_aside(row[2], Tuning.BUMP_STEP_ASIDE, 1.0)
		crowd.use_focus(FakeCrowdFocus.new(walker.position))
		var toward: Vector2 = row[2]
		var furthest := walker.position.dot(toward)
		var held := INF
		for frame in roundi(0.6 / STEP):
			crowd.step(STEP)
			furthest = maxf(furthest, walker.position.dot(toward))
			if furthest >= float(row[4]) - 1.5:
				held = minf(held, walker.position.dot(toward))
		t.check(furthest <= float(row[4]) and held <= float(row[4]) and held >= float(row[4]) - 1.5,
				"a walker at %s beside a body stops at the edge of its tile, %.0f, and stays: at %.1f, back to %.1f"
				% [row[0], absf(row[4]), absf(furthest), absf(held)])
		free_crowd(crowd)

## **A walker turns round at a van parked on the street across rather than slipping by behind it**: the van, 44px
## wide, stands with 27px of its 72px sidewalk free up the screen of it, narrower than her 28, on the low sidewalk at
## 1729 (1680 to 1707 free) and on the high one at 1897 (1848 to 1875 free), in the tile 1600 to 1632 along, tile 44.
## It covers the middle of the tile 49 (1716 to 1752) or 53 (1884 to 1920). The lane whose line is in that strip, the
## one along the houses at 1698 on the low sidewalk (tile 48) and the one at the curb at 1866 on the high (tile 52), is
## shut to the crowd's walkers, and a walker on it coming from 1540 goes no nearer the van than its near end at 1594.
## The van is recorded by hand, its tile and the lane it shuts written out.
func _test_a_walker_turns_round_where_a_van_leaves_her_no_way_by(t: TestRunner) -> void:
	for case: Array in [[Vector2i(44, 49), Vector2i(44, 48), 1690.0], [Vector2i(44, 53), Vector2i(44, 52), 1858.0]]:
		var map := _map()
		var shut := ShutLanes.new(map.lattice())
		shut.shut_to_walkers([case[1]] as Array[Vector2i])
		map.obstruct_body(1, [case[0]] as Array[Vector2i], shut)
		var crowd := a_crowd(t, map)
		var walker := an_actor(crowd, CrowdAgent.Kind.WALKER, Vector2(1540.0, case[2]), Vector2.RIGHT, 60.0)
		var furthest := _furthest(crowd, walker, Vector2.RIGHT, 6.0)
		t.check(furthest < 1594.0, "a walker at %.0f beside a van on %s turns round short of it: got to %.1f"
				% [case[2], case[0], furthest])
		free_crowd(crowd)

## **She never pushes a walker into the strip beside a van she could not pass** (`Crowd._bump()`): the van of the case
## above on the low sidewalk, its houses' lane in the tile 1600 to 1632 along shut to the crowd's walkers, and a walker
## of that lane 2px short of the tile at (1598, 1690), walking back from it. She stands still 4px off it, 2 toward the
## van and 3.5 toward the curb, so the push to the 19px the crowd clears a contact to, 10.5px, is half along the street
## and would take it 3px into the tile after its own step. It is never on the tile in the second she stands there: the
## push slides it toward the houses instead.
func _test_she_never_pushes_a_walker_into_the_strip_beside_a_van(t: TestRunner) -> void:
	var path := await _pushed_by_her(t, Vector2(1598.0, 1690.0), Vector2(1596.0, 1693.5))
	var furthest := 0.0
	for at in path:
		furthest = maxf(furthest, at.x)
	t.check(path[0] != Vector2(1598.0, 1690.0) and furthest < 1600.0,
			"a walker she pushes is not shoved into the strip beside the van: got to %.1f" % furthest)

## **A walker standing in the strip is pushed over the ground like any other** (`Navigator.step()`): one inside the
## shut tile at (1610, 1690), 10px from the houses' wall at 1680, with her 4px toward the curb, is pushed toward the
## wall by 10.5px, and stops at it rather than going into the houses.
func _test_a_walker_she_pushes_in_the_strip_stops_at_the_wall(t: TestRunner) -> void:
	var path := await _pushed_by_her(t, Vector2(1610.0, 1690.0), Vector2(1610.0, 1694.0))
	var nearest := INF
	for at in path:
		nearest = minf(nearest, at.y)
	t.check(path[0] != Vector2(1610.0, 1690.0) and nearest >= 1680.0,
			"a walker she pushes from inside the strip stops at the houses: got to %.1f" % nearest)

## Where a walker of the houses' lane beside the van at (1616, 1734), placed at `from` walking away from it before the
## van is recorded, as one already there when a van is put down is, stands on each of the physics frames of a second
## while she stands still at `her_at`. She is a stand-in (`FakeStroller`) put
## down out of the tree, which is all the crowd reads of her for a bump, and the crowd runs its own live tick on the
## tree's physics frames, the one tick that meets her (`Crowd.use_player()`). The walker is not drawn, since the rig
## hands the crowd no pictures.
func _pushed_by_her(t: TestRunner, from: Vector2, her_at: Vector2) -> Array[Vector2]:
	var map := _map()
	var crowd := a_crowd(t, map)
	var walker := an_actor(crowd, CrowdAgent.Kind.WALKER, from, Vector2.LEFT, 60.0)
	walker.hide()
	var shut := ShutLanes.new(map.lattice())
	shut.shut_to_walkers([Vector2i(44, 48)] as Array[Vector2i])
	map.obstruct_body(1, [Vector2i(44, 49)] as Array[Vector2i], shut)
	var her := FakeStroller.new()
	her.global_position = her_at
	crowd.use_player(her)
	crowd.use_focus(FakeCrowdFocus.new(walker.position))
	var path: Array[Vector2] = []
	for frame in Engine.physics_ticks_per_second:
		await t.get_tree().physics_frame
		path.append(walker.position)
	her.free()
	free_crowd(crowd)
	return path

## A car the one in front of it pushes back goes no further than the near edge of a shut row behind it.
func _test_a_car_pushed_back_stops_at_what_is_behind_it(t: TestRunner) -> void:
	for row: Array in [[Vector2(1328, 1560), Vector2.DOWN, 42, 1520.0], [Vector2(1392, 1512), Vector2.UP, 43, -1520.0]]:
		var way: Vector2 = row[1]
		var map := _map()
		map.obstruct_tiles(1, [Vector2i(36, row[2]), Vector2i(37, row[2]), Vector2i(38, row[2])] as Array[Vector2i])
		var crowd := a_crowd(t, map)
		var at: Vector2 = row[0]
		var front := a_car_at(crowd, at + way * 90.0, way)
		var behind := a_car_at(crowd, at, way)
		front.lane().be_placed_along(behind.position.y + way.y * 8.0)
		crowd.space_out_the_traffic(STEP)
		var stands := behind.position.dot(way)
		t.check(stands >= float(row[3]) and stands <= float(row[3]) + 1.0,
				"driving %s, a car pushed back stands at the edge of the shut row, %.0f: at %.1f"
				% [way, absf(row[3]), absf(stands)])
		free_crowd(crowd)

## **A car is in a junction box from its nose's first px in it to its tail's last**: the box is 240px long for a car
## driving down and 288 for one driving across.
func _test_a_car_is_in_a_box_from_its_first_px_to_its_last(t: TestRunner) -> void:
	for row: Array in [[Vector2.DOWN, Vector2(1328, 1600), 1680.0, 1920.0], [Vector2.RIGHT, Vector2(1140, 1824), 1216.0, 1504.0]]:
		var crowd := a_crowd(t, _map())
		var car := a_car_at(crowd, row[1], row[0])
		var half := TheCar.half_length(row[0])
		for place: Array in [[float(row[2]) - half - 1.0, false], [float(row[2]) - half + 1.0, true],
				[float(row[3]) + half - 1.0, true], [float(row[3]) + half + 1.0, false]]:
			car.lane().be_placed_along(place[0])
			t.check(car.junction_occupied() == (Vector2i(2, 3) if place[1] else Vector2i(-1, -1)),
					"driving %s, a car at %.0f is %s the box: %s" % [row[0], place[0], "in" if place[1] else "clear of",
					car.junction_occupied()])
		free_crowd(crowd)

# ---------------------------------------------------------------- doors and booms ---

## A hut on the middle line of a sidewalk is in front of both lanes of that sidewalk and of neither lane of the other,
## and one on the middle line of the road, where the boom is, is in front of nobody who walks.
func _test_a_hut_is_in_front_of_both_lanes_of_its_sidewalk(t: TestRunner) -> void:
	var hold := WalkerDoorHold.new(Lattices.the_players_streets())
	for row: Array in [[true, 1256.0, [1228.0, 1284.0]], [true, 1464.0, [1436.0, 1492.0]], [true, 1360.0, []],
			[false, 1716.0, [1690.0, 1742.0]], [false, 1884.0, [1858.0, 1910.0]], [false, 1800.0, []]]:
		var vertical: bool = row[0]
		var stands: float = row[1]
		hold.stand_at(Vector2(stands, 1550.0) if vertical else Vector2(1600.0, stands))
		var finds: Array = []
		for line: float in ([1228.0, 1284.0, 1436.0, 1492.0] if vertical else [1690.0, 1742.0, 1858.0, 1910.0]):
			var at := Vector2(line, 1500.0) if vertical else Vector2(1550.0, line)
			if hold.in_front_of(at, Vector2.DOWN if vertical else Vector2.RIGHT, vertical, 200.0) == 50.0:
				finds.append(line)
		t.check(finds == row[2], "a hut at %.0f is in front of the lanes at %s: %s" % [stands, row[2], finds])

## A closed boom on the middle line of a road holds the car in either lane.
func _test_a_boom_stops_both_lanes_of_its_road(t: TestRunner) -> void:
	for row: Array in [[Vector2(1328, 1400), Vector2.DOWN, Vector2(1360, 1500)], [Vector2(1392, 1640), Vector2.UP, Vector2(1360, 1540)],
			[Vector2(1530, 1824), Vector2.RIGHT, Vector2(1630, 1800)], [Vector2(1780, 1776), Vector2.LEFT, Vector2(1680, 1800)]]:
		var crowd := a_crowd(t, _map())
		var car := a_car_at(crowd, row[0], row[1])
		crowd.set_gates([GateState.new(row[2])] as Array[GateState])
		crowd.use_focus(FakeCrowdFocus.new(row[0]))
		for frame in 240:
			crowd.step(STEP)
			if car.speed() < 1.0:
				break
		var short_of_it := ((row[2] as Vector2) - car.position).dot(row[1])
		t.check(car.speed() < 1.0 and short_of_it > TheCar.half_length(row[1]), "driving %s a car comes to a stand before the boom: %.0fpx short of it at %.0fpx/s"
				% [row[1], short_of_it, car.speed()])
		free_crowd(crowd)

# ---------------------------------------------------------------- driven ---

## A car whose road is shut in mid-block drives up to it, turns round in the road it has left and goes back by the other
## lane, and no part of it comes onto the shut tiles.
func _test_a_car_turns_round_short_of_a_shut_road(t: TestRunner) -> void:
	for row: Array in [[Vector2(1328, 1380), Vector2.DOWN, Vector2i(36, 46), Vector2i(1, 0), 1616.0],
			[Vector2(1392, 1660), Vector2.UP, Vector2i(36, 39), Vector2i(1, 0), -1424.0],
			[Vector2(1520, 1824), Vector2.RIGHT, Vector2i(49, 50), Vector2i(0, 1), 1760.0],
			[Vector2(1800, 1776), Vector2.LEFT, Vector2i(42, 50), Vector2i(0, 1), -1568.0]]:
		var way: Vector2 = row[1]
		var map := _map()
		var shut: Array[Vector2i] = []
		for i in (3 if way.x == 0.0 else 2):
			shut.append((row[2] as Vector2i) + (row[3] as Vector2i) * i)
		map.obstruct_tiles(1, shut)
		var crowd := a_crowd(t, map)
		var car := a_car_at(crowd, row[0], way)
		crowd.use_focus(FakeCrowdFocus.new(row[0]))
		var nearest := -INF
		var off_the_road := 0
		var came_back := false
		for frame in 600:
			crowd.step(STEP)
			var nose := car.heading()
			for corner: Vector2 in [Vector2.ONE, Vector2(1, -1), Vector2(-1, 1), -Vector2.ONE]:
				nearest = maxf(nearest, (car.position + TheCar.footprint().place_in_it(nose, corner)).dot(way))
			off_the_road += int(not body_is_on_the_road(map, car))
			came_back = came_back or (not car.is_turning() and car.heading().is_equal_approx(-way))
			# It turns nearer the middle of the road than the lanes' lines, and has steered over to its own by here.
			if came_back and (car.position - row[0] as Vector2).dot(way) < 0.0:
				break
		var back := (Vector2(1392, 0) if way == Vector2.DOWN else Vector2(1328, 0) if way == Vector2.UP
				else Vector2(0, 1776) if way == Vector2.RIGHT else Vector2(0, 1824))
		var across := Vector2(absf(way.y), absf(way.x))
		t.check(came_back and absf((car.position - back).dot(across)) < 0.5, "driving %s at a shut road it comes back in the other lane: at %s" % [way, car.position])
		# It leaves half its own length more than its half turn needs, the margin its brake aims short by, and the 5 px
		# its circle nearer the middle takes less than the one between the two lines, which the brake leaves room for.
		var spare := TheCar.half_length(way) + CarStrategy.TURN_ROOM_MARGIN + 5.0
		t.check(nearest <= float(row[4]) and nearest > float(row[4]) - spare,
				"driving %s it turns in what is left of the road, and comes to %.1f of the %.0f it is shut at"
				% [way, absf(nearest), absf(row[4])])
		t.check(off_the_road == 0, "and its body keeps to the road (%d frames off it)" % off_the_road)
		free_crowd(crowd)

## **The eight quarter turns, driven**: from every way into the junction a car turns into each arm, onto the line of the
## lane that drives that way, and with every arm shut it turns round into the lane back.
func _test_a_car_turns_into_each_arm_and_round(t: TestRunner) -> void:
	var comes_from: Dictionary[Vector2, Vector2] = {Vector2.DOWN: Vector2(1328, 1552), Vector2.UP: Vector2(1392, 2048),
			Vector2.RIGHT: Vector2(1088, 1824), Vector2.LEFT: Vector2(1632, 1776)}
	var lines: Dictionary[Vector2, float] = {Vector2.DOWN: 1328.0, Vector2.UP: 1392.0, Vector2.LEFT: 1776.0,
			Vector2.RIGHT: 1824.0}
	for way: Vector2 in comes_from:
		for out: Vector2 in comes_from:
			if out == way:
				continue
			var open: Array[Vector2] = []
			if out != -way:
				open.append(out)
			var stands := turned_out_by(t, _map(), comes_from[way], way, open)
			var across := stands[0].x if out.x == 0.0 else stands[0].y
			t.check(stands[1].is_equal_approx(out) and absf(across - lines[out]) < 0.5,
					"driving %s and turning %s it comes out in that lane, at %.0f: it is at %.1f, heading %s"
					% [way, out, lines[out], across, stands[1]])

## A precinct beginning past the junction on one side leaves a car the arm on the other.
func _test_a_car_turns_away_from_a_precinct_past_the_junction(t: TestRunner) -> void:
	# The fourth street across is a precinct for the block right of the junction.
	var stands := turned_out_by(t, _map([Vector4i(0, 3, 2, 2)]), Vector2(1328, 1552), Vector2.DOWN, [Vector2.LEFT] as Array[Vector2])
	t.check(stands[1].is_equal_approx(Vector2.LEFT) and absf(stands[0].y - 1776.0) < 0.5,
			"it comes out in the lane west, at 1776: it is at %s, heading %s" % [stands[0], stands[1]])

## **Two cars turning round before a junction a precinct shuts, one from each side, do not hold each other**: each
## turns round in the street and comes out heading back, and neither comes to a stand on its arc. The fifth street
## across is a precinct for the three blocks from the sixth street up to the ninth, so its junction with the seventh is
## shut to cars; one car drives down the seventh street towards it and one up, one of them 170px short of the box and
## the other `spacing` further. It is driven on the player's streets, where the box is 2240 to 2480 down and the lanes
## 3760 and 3824 across, and on today's, where they are 1792 to 1984 and 2768 and 2800 (`Lattices.square_tiles()`,
## which are today's streets whatever widths the game's have): a car on the arc of a half turn in the street holds no
## box, so it is not approaching the one it turned short of.
func _test_two_cars_turning_round_before_a_shut_junction_do_not_hold_each_other(t: TestRunner) -> void:
	for row: Array in [["the player's", Lattices.the_players_streets(), 3760.0, 3824.0, 2240.0, 2480.0],
			["today's", Lattices.square_tiles(), 2768.0, 2800.0, 1792.0, 1984.0]]:
		for spacing: float in [0.0, 40.0, 90.0, 130.0, 260.0, -90.0]:
			var map := StreetMap.full(5, [Vector4i(0, 4, 5, 7)] as Array[Vector4i], row[1])
			var crowd := a_crowd(t, map)
			var down := a_car_at(crowd, Vector2(row[2], float(row[4]) - 170.0 - maxf(spacing, 0.0)), Vector2.DOWN)
			var up := a_car_at(crowd, Vector2(row[3], float(row[5]) + 170.0 + maxf(-spacing, 0.0)), Vector2.UP)
			crowd.use_focus(FakeCrowdFocus.new(Vector2(row[2], (float(row[4]) + float(row[5])) * 0.5)))
			var came_back: Dictionary[CrowdAgent, bool] = {down: false, up: false}
			var stood: Dictionary[CrowdAgent, float] = {down: 0.0, up: 0.0}
			var longest: Dictionary[CrowdAgent, float] = {down: 0.0, up: 0.0}
			for frame in roundi(12.0 / STEP):
				var was: Dictionary[CrowdAgent, Vector2] = {down: down.position, up: up.position}
				crowd.step(STEP)
				for car: CrowdAgent in [down, up]:
					var on_the_arc := car.lane().is_in_the_arc()
					stood[car] = stood[car] + STEP if on_the_arc and car.position.distance_to(was[car]) < 0.05 else 0.0
					longest[car] = maxf(longest[car], stood[car])
					var way := Vector2.UP if car == down else Vector2.DOWN
					came_back[car] = came_back[car] or (not car.is_turning() and car.heading().is_equal_approx(way))
				if came_back[down] and came_back[up]:
					break
			t.check(came_back[down] and came_back[up] and longest[down] < 0.1 and longest[up] < 0.1,
					"on %s streets, two cars %.0fpx apart turn round before the shut junction and come back (%s and %s), "
					% [row[0], spacing, came_back[down], came_back[up]]
					+ "neither standing on its arc: %.2fs and %.2fs" % [longest[down], longest[up]])
			free_crowd(crowd)

## A walker turns into a street whose sidewalk is free for five tiles from where it turns, though it is shut after them:
## the bodies stand on tile 44 and the walker on 39.
func _test_a_walker_turns_by_what_stands_where_it_lands(t: TestRunner) -> void:
	var turned := 0
	for seed_value in 8:
		var map := _map()
		map.obstruct_tiles(1, [Vector2i(39, 55), Vector2i(40, 55), Vector2i(44, 48), Vector2i(44, 49), Vector2i(44, 52),
				Vector2i(44, 53), Vector2i(32, 48), Vector2i(32, 49), Vector2i(32, 52), Vector2i(32, 53)] as Array[Vector2i])
		var crowd := a_crowd(t, map)
		var walker := an_actor(crowd, CrowdAgent.Kind.WALKER, Vector2(1436, 1600), Vector2.DOWN, 60.0, seed_value)
		crowd.use_focus(FakeCrowdFocus.new(walker.position))
		for frame in 420:
			crowd.step(STEP)
			if not walker.travelling_vertically():
				turned += 1
				break
		free_crowd(crowd)
	t.check(turned >= 3, "some of the walkers turn into it (%d of 8)" % turned)

## The way a walker placed at `at` and going down goes once it has left the street it is on, or `Vector2.UP` where it
## turns round in it: with bodies on `shut`, ten seconds of the crowd's ticks.
func _goes_off(t: TestRunner, at: Vector2, shut: Array[Vector2i], seed_value: int) -> Vector2:
	var map := _map()
	map.obstruct_tiles(1, shut)
	var crowd := a_crowd(t, map)
	var walker := an_actor(crowd, CrowdAgent.Kind.WALKER, at, Vector2.DOWN, 60.0, seed_value)
	crowd.use_focus(FakeCrowdFocus.new(at))
	for frame in 600:
		crowd.step(STEP)
		if walker.heading() != Vector2.DOWN:
			break
	var way := walker.heading()
	free_crowd(crowd)
	return way

## A walker that comes to bodies right past the junction turns the corner on the last sidewalk of it, and goes back from
## none. At the edge of the map, where the first street up has no arm to the left, every one takes the arm to the right.
func _test_a_walker_turns_the_corner_before_a_shut_sidewalk(t: TestRunner) -> void:
	var ways := {}
	var at_the_edge := {}
	for seed_value in 8:
		ways[_goes_off(t, Vector2(1436, 1600), [Vector2i(39, 54), Vector2i(40, 54)] as Array[Vector2i], seed_value)] = true
		at_the_edge[_goes_off(t, Vector2(276, 1600), [Vector2i(5, 54), Vector2i(6, 54)] as Array[Vector2i], seed_value)] = true
	t.check(not ways.has(Vector2.UP) and not ways.has(Vector2.DOWN), "none goes back or on: %s" % [ways.keys()])
	t.check(at_the_edge.keys() == [Vector2.RIGHT], "at the map's edge all go right: %s" % [at_the_edge.keys()])

## Walkers whose sidewalk is shut past the junction turn there or go back, and each that turns does it on a sidewalk of
## the new street and goes down a lane of that sidewalk.
func _test_a_walker_that_turns_lands_on_a_sidewalk(t: TestRunner) -> void:
	for row: Array in [[Vector2(1436, 1600), Vector2.DOWN, [Vector2i(39, 55), Vector2i(40, 55)]],
			[Vector2(1436, 2000), Vector2.UP, [Vector2i(39, 46), Vector2i(40, 46)]],
			[Vector2(1136, 1858), Vector2.RIGHT, [Vector2i(42, 52), Vector2i(42, 53)]],
			[Vector2(1584, 1858), Vector2.LEFT, [Vector2i(32, 52), Vector2i(32, 53)]]]:
		var vertical: bool = (row[1] as Vector2).x == 0.0
		# The road of the street it turns into, and the middle of it.
		var road := Vector2(72.0, 168.0) if vertical else Vector2(80.0, 208.0)
		var middle := (road.x + road.y) * 0.5
		var lanes := ACROSS_WALKERS if vertical else UP_WALKERS
		var turned := 0
		var astray: Array[String] = []
		for seed_value in 8:
			var map := _map()
			var bodies: Array[Vector2i] = []
			bodies.assign(row[2])
			map.obstruct_tiles(1, bodies)
			var crowd := a_crowd(t, map)
			var walker := an_actor(crowd, CrowdAgent.Kind.WALKER, row[0], row[1], 60.0, seed_value)
			crowd.use_focus(FakeCrowdFocus.new(row[0]))
			# Long enough on the new street to have walked over to its lane, and not yet at the next junction.
			var since := 0.0
			var turned_at := 0.0
			for frame in 900:
				crowd.step(STEP)
				if walker.travelling_vertically() == vertical:
					since = 0.0
					continue
				if since == 0.0:
					turned_at = _into_its_street(walker.position, not vertical)
				since += STEP
				if since > 3.0:
					turned += 1
					var into := _into_its_street(walker.position, not vertical)
					if (turned_at > road.x and turned_at < road.y) \
							or not _on_one_of(lanes.slice(0, 2) if turned_at < middle else lanes.slice(2), into):
						astray.append("from %.0f to %.0f" % [turned_at, into])
					break
			free_crowd(crowd)
		t.check(turned >= 3, "fixture: walking %s, some of the walkers turn (%d)" % [row[1], turned])
		t.check(astray.is_empty(), "walking %s, whoever turns keeps to the side it turned on: %s" % [row[1], astray])

# ---------------------------------------------------------------- a whole crowd ---

## How long a car or a walker stands before it has to have a reason to, in seconds.
const STANDS := 1.0

## **A morning's crowd walks and drives for a minute and everybody stays where they belong**: nobody is in a wall, no
## walker is on a road outside a crosswalk, no part of a car is off the road, and whoever stands has a reason: a car is
## at the line before a junction or behind another car, or waits a moment for the lane its half turn lands in, and a walker is at a curb, for the light or a car, with no door and no event on the map.
## Asked on the player's streets and on ones of 32px tiles (`Lattices.square_tiles()`), where a car's body is not: one
## put down with its middle on the road can stand with its nose over a precinct's paving there.
func _test_a_crowd_goes_about_for_a_minute(t: TestRunner) -> void:
	_go_about_for_a_minute(t, "the player's", Lattices.the_players_streets(), true)
	_go_about_for_a_minute(t, "square-tiled", Lattices.square_tiles(), false)

func _go_about_for_a_minute(t: TestRunner, streets: String, lattice: StreetLattice, asks_the_cars_bodies: bool) -> void:
	# The fourth street up is a precinct for a block and the sixth across one for three, so the crowd has one each
	# way to walk on and to drive round, and turns round in the street before the junctions the second one shuts.
	var map := StreetMap.full(5, [Vector4i(1, 3, 2, 3), Vector4i(0, 5, 5, 7)] as Array[Vector4i], lattice)
	var lights := TrafficSignals.new(map)
	var curbs := CurbPlaces.new(map, lights)
	var crowd := a_crowd(t, map, null, lights)
	var middle := map.world_size() * 0.5
	crowd.start_day(2, _rng(1), middle)
	crowd.use_focus(FakeCrowdFocus.new(middle))
	const TICK := 1.0 / 30.0
	var stood: Dictionary[CrowdAgent, float] = {}
	var stands_at: Dictionary[CrowdAgent, Vector2] = {}
	var turned: Dictionary[CrowdAgent, bool] = {}
	var headed: Dictionary[CrowdAgent, bool] = {}
	var astray: Array[String] = []
	var idle: Array[String] = []
	for frame in roundi(60.0 / TICK):
		crowd.step(TICK)
		curbs.refresh()
		for agent in crowd.agents():
			var at := agent.position
			stood[agent] = stood.get(agent, 0.0) + TICK if at.distance_to(stands_at.get(agent, Vector2.INF)) < 0.05 else 0.0
			stands_at[agent] = at
			if headed.get(agent, agent.travelling_vertically()) != agent.travelling_vertically():
				turned[agent] = true
			headed[agent] = agent.travelling_vertically()
			if not agent.is_car() and stood[agent] > 0.0 and _waits_at_a_curb(crowd, curbs, agent):
				# Once his reason is gone he has the ticks between two looks to see it.
				stood[agent] = minf(stood[agent], STANDS - WaitAtTheCurb.LOOKS_EVERY * TICK)
			if stood[agent] > STANDS and not (agent.is_car() and (_has_to_wait(crowd, agent) or _waits_for_the_lane_back(crowd, lattice, agent, stood[agent]))):
				idle.append("%s at %s" % ["a car" if agent.is_car() else "a walker", at])
			if frame % 5 != 0:
				continue
			var ground := map.tile_type_at_world(at)
			if ground == GameEnums.TileType.BUILDING or (asks_the_cars_bodies and agent.is_car() and not body_is_on_the_road(map, agent)) \
					or (ground == GameEnums.TileType.ROAD and not agent.is_car()):
				astray.append("%s at %s" % ["a car" if agent.is_car() else "a walker", at])
	var cars := turned.keys().filter(func(agent: CrowdAgent) -> bool: return agent.is_car()).size()
	t.check(cars > 0 and turned.size() > cars, "on %s streets, fixture: cars and walkers turn in the minute (%d and %d)"
			% [streets, cars, turned.size() - cars])
	t.check(astray.is_empty(), "on %s streets nobody is where they may not be: %d times, %s" % [streets, astray.size(), astray.slice(0, 4)])
	t.check(idle.is_empty(), "on %s streets nobody stands still for no reason: %d times, %s" % [streets, idle.size(), idle.slice(0, 4)])
	free_crowd(crowd)

## Whether a walker that stands is at a curb (`WaitAtTheCurb`) with a reason: the main road's light for people on foot is red,
## or a car is at the junction or comes to it.
func _waits_at_a_curb(crowd: Crowd, curbs: CurbPlaces, walker: CrowdAgent) -> bool:
	# One who waits reports that he goes nowhere; one who is stuck behind something does not.
	if walker.velocity() != Vector2.ZERO:
		return false
	var lane := walker.lane()
	var ground := curbs.ground(lane.is_vertical())
	var road := ground.road_from(lane.position_along(), lane.direction())
	var ahead := ground.distance_to_the_curb(road, lane.position_along(), lane.direction())
	if ahead <= -WaitAtTheCurb.PUSHED_OVER or ahead >= curbs.reach(ground):
		return false
	if curbs.is_red(lane.is_vertical(), road, lane.corridor_index()):
		return true
	# As far off as a car comes from while he goes over.
	var takes := (ahead + ground.road_px()) / walker.speed()
	return crowd.agents().any(func(car: CrowdAgent) -> bool:
		return car.is_car() and car.position.distance_to(walker.position) < car.lane().cruise_speed() * takes + TheCar.least_gap(car.heading()))

## Whether a car that has stood for `seconds` waits for the lane its half turn in the street lands in: another car is in the
## road that turn keeps free there (`CarTurn.landing()`, `CarTurn.room_behind_landing()`), or has booked it for a turn of
## its own. It has then not stood longer than a car takes to drive its own gap clear at the pace of a turn, and a tenth of
## a second to come to its stand: one that stands on after that has no reason to.
func _waits_for_the_lane_back(crowd: Crowd, lattice: StreetLattice, car: CrowdAgent, seconds: float) -> bool:
	var gap := TheCar.least_gap(car.heading())
	if car.is_turning() or seconds > gap / Tuning.CAR_TURN_SPEED + 0.1:
		return false
	var lane := car.lane()
	var back := CrowdLanes.road_lane(lane.street(), -lane.direction())
	var turn := CarTurn.about_face(lattice, lane.is_vertical(), lane.direction(), lane.corridor_index(), lane.lane_index(),
			lane.position_across(), lane.position_along(), back, Vector2i(-1, -1), TheCar.footprint())
	var key := LaneMover.make_lane_key(lane.is_vertical(), lane.corridor_index(), back, -lane.direction())
	for other in crowd.agents():
		if not other.is_car() or other == car:
			continue
		var there := INF
		if other.is_turning() and other.turn_lane_key() == key:
			there = other.turn_landing()
		elif other.lane_key() == key:
			there = other.queue_position()
		if there < turn.landing() + gap and there > turn.landing() - turn.room_behind_landing() - gap:
			return true
	return false

## Whether a car that stands is at the line before a junction or has another car a gap ahead of it in its lane. A car
## on the arc of a turn has neither: it is past the line, and a car standing there is in the way of whoever it turns
## across.
func _has_to_wait(crowd: Crowd, car: CrowdAgent) -> bool:
	if car.lane().is_in_the_arc():
		return false
	if car.distance_to_junction() < Tuning.CAR_STOP_LINE_SPARE + 8.0:
		return true
	for other in crowd.agents():
		var ahead := (other.position - car.position).dot(car.heading())
		if other.is_car() and ahead > 0.0 and ahead < TheCar.least_gap(other.heading()) + 10.0 \
				and absf((other.position - car.position).cross(car.heading())) < 20.0:
			return true
	return false
