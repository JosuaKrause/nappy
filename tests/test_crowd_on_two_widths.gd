extends "res://tests/crowd_street_rig.gd"
## **The crowd on streets whose two directions differ in width**: seven tiles up the screen, with a road of three,
## and six across it, with a road of two. The crowd's own suites stand on the game's streets, where a street's cut
## and the cut of the streets crossing it are equal, so a place that asks for the one and is handed the other
## answers the same there. Here it does not, and each check is of a place that has to name the direction it means.
##
## **It combines the crowd with the streets it goes on** (`Crowd`, `CrowdAgent`, `CrowdField`, `CrowdLanes`,
## `CrowdPockets`, `WalkerDoorHold` over a `StreetMap`), since what it asks is whether the one reads the other, which
## no part can answer alone.
##
## **Every place is written out**, from this: a street up the screen starts every 480px, at 0, with its curbs 64
## and 160px in, its cars going down at 88 and up at 136, and its walkers at 8, 56, 168 and 216. A street across
## starts every 448px, with its curbs 64 and 128px in, its cars going west at 80 and east at 112, and its walkers
## at 8, 56, 136 and 184.

const UP_PERIOD := 480.0
const ACROSS_PERIOD := 448.0
const UP_CARS: Array[float] = [88.0, 136.0]
const ACROSS_CARS: Array[float] = [80.0, 112.0]
const UP_WALKERS: Array[float] = [8.0, 56.0, 168.0, 216.0]
const ACROSS_WALKERS: Array[float] = [8.0, 56.0, 136.0, 184.0]
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_test_which_lanes_a_walker_may_use(t)
	_test_which_way_the_road_beside_a_sidewalk_drives(t)
	_test_the_main_roads_sidewalk(t)
	_test_the_streets_round_a_point(t)
	_test_the_ends_of_a_stretch(t)
	_test_a_car_comes_in_at_a_stretchs_ends_out_of_view(t)
	_test_a_drawn_car_is_in_a_lane_of_its_street(t)
	_test_a_morning_of_even_walkers_fills_every_sidewalk_lane(t)
	_test_an_agent_knows_its_street_and_the_one_it_crosses(t)
	_test_a_third_tile_of_road_leads_out_of_a_pocket(t)
	_test_a_door_is_in_front_of_whoever_walks_its_street(t)
	_test_a_sidewalk_is_shut_by_a_body_on_each_of_its_lanes(t)
	_test_a_precinct_is_shut_by_bodies_all_the_way_across(t)
	_test_a_shut_lane_stops_its_own_cars_alone(t)
	_test_a_walker_that_turns_lands_on_a_sidewalk(t)
	_test_a_car_enters_a_box_it_can_clear(t)
	_test_a_car_turns_into_each_arm(t)
	_test_a_car_turns_round_in_the_box(t)
	_test_a_car_in_the_box_drives_on_past_a_booked_landing(t)

## The streets of a full map on that lattice, its main road the sixth street up.
static func _map(precincts: Array[Vector4i] = []) -> CityMap:
	return StreetMap.full(5, precincts, Lattices.seven_up_six_across(8, 2))

static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

## How far into its street somebody going along it stands, from the street's low edge.
static func _into_its_street(at: Vector2, vertical: bool) -> float:
	return fposmod(at.x, UP_PERIOD) if vertical else fposmod(at.y, ACROSS_PERIOD)

## Whether `at` is, within half a pixel, on one of `lines`.
static func _on_one_of(lines: Array[float], at: float) -> bool:
	return lines.any(func(line: float) -> bool: return absf(line - at) < 0.5)

# ---------------------------------------------------------------- lanes ---

func _test_which_lanes_a_walker_may_use(t: TestRunner) -> void:
	# A precinct on the fourth street up, its third and fourth blocks, and one on the eighth street across.
	var map := _map([Vector4i(1, 3, 2, 3), Vector4i(0, 7, 7, 8)])
	for row: Array in [[true, 2, 36, [0, 1, 5, 6]], [true, 3, 36, [0, 1, 2, 3, 4, 5, 6]],
			[false, 2, 114, [0, 1, 4, 5]], [false, 7, 114, [0, 1, 2, 3, 4, 5]]]:
		var lanes := CrowdLanes.walkable_offsets(map, row[0], row[1], row[2])
		t.check(lanes == (row[3] as Array), "street %d %s: a walker's lanes are %s, not %s"
				% [row[1], "up" if row[0] else "across", row[3], lanes])

func _test_which_way_the_road_beside_a_sidewalk_drives(t: TestRunner) -> void:
	var map := _map()
	# The third street up lies on tiles 30 to 36 and the fourth across on 42 to 47; each asked in mid-block.
	for row: Array in [[Vector2i(30, 38), Vector2.DOWN], [Vector2i(36, 38), Vector2.UP],
			[Vector2i(40, 42), Vector2.LEFT], [Vector2i(40, 47), Vector2.RIGHT]]:
		t.check(CrowdLanes.way_beside(map, row[0]) == row[1],
				"beside %s the cars drive %s, not %s" % [row[0], row[1], CrowdLanes.way_beside(map, row[0])])

func _test_the_main_roads_sidewalk(t: TestRunner) -> void:
	# The sixth street up starts at tile 75, its inner west sidewalk is tile 76, and the map is 160 tiles down.
	var at := CrowdLanes.arterial_pavement(_map())
	t.check(at == Vector2(76.5, 80.5) * 32.0, "the main road's sidewalk is at %s" % at)

# ---------------------------------------------------------------- field ---

func _test_the_streets_round_a_point(t: TestRunner) -> void:
	# 800px each way of (2700, 2500): 1900 to 3500 across the screen, 1700 to 3300 down it.
	var field := CrowdField.new(_map(), Vector2(2700, 2500))
	t.check(field.half_extent() == 800.0, "fixture: the field reaches 800px")
	t.check(field.corridor_range(true) == Vector2i(3, 7) and field.corridor_range(false) == Vector2i(3, 7),
			"streets 3 to 7 up and 3 to 7 across: %s and %s" % [field.corridor_range(true), field.corridor_range(false)])

## A map showing two pieces of street: eight tiles of the seventh street across, in mid-block, and the third street
## up from row 60 to the far edge of the box at rows 84 to 89, with the box at 70 to 75 on the way.
func _two_pieces() -> CityMap:
	var map := _map()
	var tiles: Array[Vector2i] = []
	for along in range(97, 105):
		for across in range(84, 90):
			tiles.append(Vector2i(along, across))
	for along in range(60, 90):
		for across in range(30, 37):
			tiles.append(Vector2i(across, along))
	var types: Array[GameEnums.TileType] = []
	for tile in tiles:
		types.append(map.tile_at(tile))
	map.begin_stretch()
	for i in tiles.size():
		map.add_stretch_tile(tiles[i], types[i])
	map.show_stretch()
	return map

## A piece of street ends where it is cut off with at least a box of it behind: the side of a box six tiles deep is
## no end of the street across, whose box is seven.
func _test_the_ends_of_a_stretch(t: TestRunner) -> void:
	var field := CrowdField.new(_two_pieces(), Vector2.ZERO)
	field.use_stretch()
	var ends: Array[String] = []
	for end in field.ends_of_the_stretch():
		ends.append("%s %d at %d, in %d" % ["up" if end["vertical"] else "across", end["corridor"], end["along"],
				int(end["direction"])])
	ends.sort()
	t.check(ends == (["across 6 at 104, in -1", "across 6 at 97, in 1", "up 2 at 60, in 1", "up 2 at 89, in -1"]
			as Array[String]), "the ends are the four the streets are cut off at: %s" % [ends])

## Looked at from 454px west of the street's middle, 1072, a car may come in at its north end: 80px nearer, where the
## street would lie were it one across the screen, it would be in view, 420px or less away.
func _test_a_car_comes_in_at_a_stretchs_ends_out_of_view(t: TestRunner) -> void:
	var map := _two_pieces()
	var field := CrowdField.new(map, Vector2.ZERO)
	field.use_stretch()
	field.centre_on(Vector2(1072.0 - 454.0, 60.5 * 32.0))
	var came_in := {}
	for i in 24:
		var car := CrowdAgent.new()
		car.setup(CrowdAgent.Kind.CAR, map, field, i, 0.0)
		car.lane().be_recycled()
		came_in[car.position] = true
		car.free()
	t.check(came_in.has(Vector2(1048.0, 60.5 * 32.0)), "a car comes in at the north end, in the lane down: %s"
			% [came_in.keys()])
	t.check(came_in.has(Vector2(1096.0, 89.5 * 32.0)), "and at the south end, in the lane up")

# ---------------------------------------------------------------- placing ---

func _test_a_drawn_car_is_in_a_lane_of_its_street(t: TestRunner) -> void:
	var map := _map()
	var field := CrowdField.new(map, Vector2(2700, 2500))
	var seen := {}
	var astray: Array[Vector2] = []
	for i in 80:
		var car := CrowdAgent.new()
		car.setup(CrowdAgent.Kind.CAR, map, field, i, float(i % 2))
		var vertical := car.travelling_vertically()
		var into := _into_its_street(car.position, vertical)
		var lanes := UP_CARS if vertical else ACROSS_CARS
		if not _on_one_of(lanes, into):
			astray.append(car.position)
		seen["%s %d %s" % ["up" if vertical else "across", roundi(into), car.heading()]] = true
		car.free()
	t.check(astray.is_empty(), "every car is on a lane's line: %s" % [astray])
	var ways: Array = seen.keys()
	ways.sort()
	t.check(ways == ["across 112 (1.0, 0.0)", "across 80 (-1.0, 0.0)", "up 136 (0.0, -1.0)", "up 88 (0.0, 1.0)"],
			"and the four lanes are driven the way of each: %s" % [ways])

## Walkers spread evenly (`uniform_walkers`) stand in every lane of both sidewalks of both directions, in mid-block.
func _test_a_morning_of_even_walkers_fills_every_sidewalk_lane(t: TestRunner) -> void:
	var map := _map()
	var crowd := a_crowd(t, map)
	crowd.start_day(1, _rng(1), Vector2(2700, 2500), true, false, true)
	var lanes := {true: {}, false: {}}
	var in_a_box := 0
	for agent in crowd.agents():
		if agent.is_car():
			continue
		var vertical := agent.travelling_vertically()
		lanes[vertical][_into_its_street(agent.position, vertical)] = true
		# Past the street that crosses its own: 192px of a street across, 224 of a street up.
		in_a_box += int(fposmod(agent.position.y, ACROSS_PERIOD) < 192.0 if vertical
				else fposmod(agent.position.x, UP_PERIOD) < 224.0)
	for vertical: bool in [true, false]:
		var found: Array = (lanes[vertical] as Dictionary).keys()
		found.sort()
		t.check(found == ((UP_WALKERS if vertical else ACROSS_WALKERS) as Array),
				"walkers stand in every sidewalk lane of the streets %s: %s" % ["up" if vertical else "across", found])
	t.check(in_a_box == 0, "and none in a junction box (%d)" % in_a_box)
	free_crowd(crowd)

func _test_an_agent_knows_its_street_and_the_one_it_crosses(t: TestRunner) -> void:
	var map := _map()
	var crowd := a_crowd(t, map)
	for row: Array in [[Vector2(1048, 1250), Vector2.DOWN, 7, 6], [Vector2(1240, 1008), Vector2.RIGHT, 6, 7]]:
		var car := _a_car(crowd, row[0], row[1])
		t.check(car.lane().street().width() == row[2] and car.lane().crossing_street().width() == row[3],
				"a car driving %s is on a street %d wide and comes to one %d wide" % [row[1], row[2], row[3]])
	free_crowd(crowd)

# ---------------------------------------------------------------- what stands in a street ---

## The third street up with the first two tiles of its road closed on rows 49 and 53 leaves a car between them the third
## tile to come out by; with the whole road closed on both, the rows between are a pocket.
func _test_a_third_tile_of_road_leads_out_of_a_pocket(t: TestRunner) -> void:
	var map := _map()
	var pockets := CrowdPockets.new()
	var closed: Array[Vector2i] = [Vector2i(32, 49), Vector2i(33, 49), Vector2i(32, 53), Vector2i(33, 53)]
	map.close_streets([FakeClosure.new(closed)] as Array[RoadClosure])
	pockets.refresh(map)
	t.check(not pockets.holds(Vector2i(32, 51)), "a car leaves by the third tile of the road")
	closed.append_array([Vector2i(34, 49), Vector2i(34, 53)] as Array[Vector2i])
	map.close_streets([FakeClosure.new(closed)] as Array[RoadClosure])
	pockets.refresh(map)
	t.check(pockets.holds(Vector2i(32, 51)) and not pockets.holds(Vector2i(32, 48)),
			"and is in a pocket with the whole road closed, and in none on the way to the junction")

## A hut on the outer sidewalk tile of a street is in front of whoever walks down that street, and of nobody whose
## street does not lie there.
func _test_a_door_is_in_front_of_whoever_walks_its_street(t: TestRunner) -> void:
	var hold := WalkerDoorHold.new(Lattices.seven_up_six_across(8, 2))
	# The second street up lies on tiles 15 to 21 and the second across on 14 to 19.
	hold.stand_at(Vector2(21.5, 25.5) * 32.0)
	t.check(hold.in_front_of(hold.stands_at() + Vector2(0, -60), Vector2.DOWN, true, 200.0) == 60.0,
			"a door on tile 21 is on the street up")
	t.check(hold.in_front_of(hold.stands_at() + Vector2(-60, 0), Vector2.RIGHT, false, 200.0) == INF,
			"and row 25 on none across")
	hold.stand_at(Vector2(25.5, 14.5) * 32.0)
	t.check(hold.in_front_of(hold.stands_at() + Vector2(-60, 0), Vector2.RIGHT, false, 200.0) == 60.0,
			"a door on row 14 is on the street across")
	t.check(hold.in_front_of(hold.stands_at() + Vector2(0, -60), Vector2.DOWN, true, 200.0) == INF,
			"and tile 25 on none up")

## A walker's way down a sidewalk is shut by a body on each of its two lanes in one row, and by a body on one it is not.
func _test_a_sidewalk_is_shut_by_a_body_on_each_of_its_lanes(t: TestRunner) -> void:
	# The east sidewalk of the third street up, tiles 35 and 36, and the south one of the fourth across, 46 and 47.
	for row: Array in [[Vector2(1128, 1600), Vector2.DOWN, Vector2i(35, 52), Vector2i(36, 52)],
			[Vector2(1240, 1480), Vector2.RIGHT, Vector2i(41, 46), Vector2i(41, 47)]]:
		var map := _map()
		var crowd := a_crowd(t, map)
		var walker := _an_actor(crowd, CrowdAgent.Kind.WALKER, row[0], row[1], 60.0)
		var vertical: bool = row[1] == Vector2.DOWN
		map.obstruct_tiles(1, [row[2]] as Array[Vector2i])
		t.check(not walker.lane().strategy().cannot_go_on(vertical, row[2]),
				"walking %s, a body on %s leaves the other lane" % [row[1], row[2]])
		map.obstruct_tiles(2, [row[3]] as Array[Vector2i])
		t.check(walker.lane().strategy().cannot_go_on(vertical, row[2])
				and walker.lane().strategy().cannot_go_on(vertical, row[3]),
				"and with one on %s besides, the sidewalk is shut" % row[3])
		free_crowd(crowd)

## A precinct seven tiles wide is shut by bodies on all seven, and leaves a way by the seventh.
func _test_a_precinct_is_shut_by_bodies_all_the_way_across(t: TestRunner) -> void:
	for open: bool in [true, false]:
		var map := _map([Vector4i(1, 3, 2, 3)])
		var crowd := a_crowd(t, map)
		# The fourth street up lies on tiles 45 to 51; the walker stands on 48, four rows short of the bodies.
		var walker := _an_actor(crowd, CrowdAgent.Kind.WALKER, Vector2(48.5, 35.5) * 32.0, Vector2.DOWN, 60.0)
		var bodies: Array[Vector2i] = []
		for x in range(45, 51 if open else 52):
			bodies.append(Vector2i(x, 39))
		map.obstruct_tiles(1, bodies)
		t.check(walker.lane().strategy().cannot_go_on(true, Vector2i(48, 39)) == not open,
				"six bodies leave the seventh tile" if open else "seven leave none")
		free_crowd(crowd)

## A fire truck stopped in the near lane of a road three wide (its 53px centred on that lane's line) stops the cars
## driving down, and the ones driving up go past it; in the far lane, the other way round.
func _test_a_shut_lane_stops_its_own_cars_alone(t: TestRunner) -> void:
	for stands: float in [1048.0, 1096.0]:
		var map := _map()
		var crowd := a_crowd(t, map)
		var truck := GroundShape.rect(Vector2(55.0, 26.6))
		var at := Vector2(stands, 1680.0)
		var shut := ShutLanes.new(map.lattice())
		shut.shut_by(truck, at, Vector2.DOWN)
		map.obstruct_body(1, truck.tiles_under(TileGrid.even(), at, Vector2.DOWN), shut)
		var down := _a_car(crowd, Vector2(1048, 1580), Vector2.DOWN)
		var up := _a_car(crowd, Vector2(1096, 1780), Vector2.UP)
		t.check(down.lane().strategy().cannot_go_on(true, Vector2i(32, 52)) == (stands == 1048.0)
				and up.lane().strategy().cannot_go_on(true, Vector2i(34, 52)) == (stands == 1096.0),
				"a truck standing at %.0f shuts its own lane and leaves the other" % stands)
		free_crowd(crowd)

# ---------------------------------------------------------------- driven ---

## An agent of `crowd` placed by hand, as a task scene's is.
func _an_actor(crowd: Crowd, kind: CrowdAgent.Kind, at: Vector2, way: Vector2, speed: float,
		seed_value := 7) -> CrowdAgent:
	var placed := crowd.add_recipe_actor("rig-%d" % crowd.agent_count(), kind, at, way, speed, seed_value)
	assert(placed["error"] == "", "the rig's agent is placed: %s" % placed["error"])
	return placed["actor"]

func _a_car(crowd: Crowd, at: Vector2, way: Vector2) -> CrowdAgent:
	return _an_actor(crowd, CrowdAgent.Kind.CAR, at, way, Tuning.CAR_SPEED.x)

## Walkers whose sidewalk is shut past the next box turn there or go back, and each that turns goes down a lane of the
## new street's sidewalk on the side it turned on, rather than over the road to the other.
func _test_a_walker_that_turns_lands_on_a_sidewalk(t: TestRunner) -> void:
	# Coming to the box of the third street up and the fourth across, (960, 1344) to (1184, 1536).
	for row: Array in [[Vector2(1128, 1250), Vector2.DOWN, [Vector2i(35, 49), Vector2i(36, 49)]],
			[Vector2(1128, 1640), Vector2.UP, [Vector2i(35, 40), Vector2i(36, 40)]],
			[Vector2(880, 1480), Vector2.RIGHT, [Vector2i(38, 46), Vector2i(38, 47)]],
			[Vector2(1264, 1480), Vector2.LEFT, [Vector2i(28, 46), Vector2i(28, 47)]]]:
		var vertical: bool = (row[1] as Vector2).x == 0.0
		# The middle of the street it turns onto, and its sidewalk lanes on the two sides of it.
		var middle := 96.0 if vertical else 112.0
		var lanes := ACROSS_WALKERS if vertical else UP_WALKERS
		var turned := 0
		var astray: Array[String] = []
		for seed_value in 8:
			var map := _map()
			var bodies: Array[Vector2i] = []
			bodies.assign(row[2])
			map.obstruct_tiles(1, bodies)
			var crowd := a_crowd(t, map)
			var walker := _an_actor(crowd, CrowdAgent.Kind.WALKER, row[0], row[1], 60.0, seed_value)
			crowd.use_focus(FakeCrowdFocus.new(row[0]))
			# Long enough on the new street to have walked over to its lane, and not yet at the next box.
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
					if not _on_one_of(lanes.slice(0, 2) if turned_at < middle else lanes.slice(2), into):
						astray.append("from %.0f to %.0f" % [turned_at, into])
					break
			free_crowd(crowd)
		t.check(turned >= 3, "fixture: walking %s, some of the walkers turn (%d)" % [row[1], turned])
		t.check(astray.is_empty(), "walking %s, whoever turns keeps to the side it turned on: %s" % [row[1], astray])

## **A car enters a box where it can stand past it**: 66px, a car's least gap, between the box's far side and somebody
## standing in its lane. A box 192px deep leaves 82 before a figure 274px from its near side, and the car goes in; one
## 224 deep leaves 50 before the same figure, and the car stays out.
func _test_a_car_enters_a_box_it_can_clear(t: TestRunner) -> void:
	# Down the third street up to the box that starts at 1344, and east along the third street across to the one at 1440.
	for row: Array in [[Vector2(1048, 1230), Vector2.DOWN, 1344.0, true], [Vector2(1320, 1008), Vector2.RIGHT, 1440.0, false]]:
		var start: Vector2 = row[0]
		var way: Vector2 = row[1]
		var edge: float = row[2]
		var map := _map()
		var crowd := a_crowd(t, map)
		var figure := MoveProposal.new()
		figure.use_body_radius(12.0)
		figure.be_walked_round(true)
		# It steps there from a few pixels off: a car gives way to nobody who has never moved.
		var stands := start + way * (edge + 274.0 + 12.0 - start.dot(way))
		map.list_move(figure, stands + way * 6.0)
		var car := _a_car(crowd, start, way)
		crowd.use_focus(FakeCrowdFocus.new(start))
		var furthest := -INF
		for frame in 300:
			crowd.step(STEP)
			if frame == 1:
				figure.place(stands)
			furthest = maxf(furthest, car.position.dot(way) + 26.0)
		t.check(furthest > edge + 96.0 if row[3] else furthest <= edge,
				"driving %s its nose comes %.0fpx into the box" % [way, furthest - edge])
		free_crowd(crowd)

## The streets leaving the junction of the third street up and the fourth across, by the way out.
const ARMS := {Vector2.DOWN: Vector3i(2, 3, 1), Vector2.UP: Vector3i(2, 2, 1), Vector2.RIGHT: Vector3i(2, 3, 0),
		Vector2.LEFT: Vector3i(1, 3, 0)}

## A car four tiles short of that junction, driving `way`, with every arm but `open` and the one it comes by held for
## the day, driven until it has made one turn or twelve seconds are up: where it stands then and which way it points.
func _turned_out_by(t: TestRunner, way: Vector2, open: Array[Vector2]) -> PackedVector2Array:
	var map := _map()
	for out: Vector2 in ARMS:
		if out != -way and not out in open:
			map.hold_segment(ARMS[out], HeldStreets.Why.SEAL)
	var crowd := a_crowd(t, map)
	var from: Dictionary[Vector2, Vector2] = {Vector2.DOWN: Vector2(1048, 1216), Vector2.UP: Vector2(1096, 1664),
			Vector2.RIGHT: Vector2(832, 1456), Vector2.LEFT: Vector2(1312, 1424)}
	var car := _a_car(crowd, from[way], way)
	var turning := false
	var off_the_road := 0
	for frame in 720:
		crowd.use_focus(FakeCrowdFocus.new(car.position))
		crowd.step(STEP)
		if car.is_turning():
			turning = true
			off_the_road += int(not _is_on_the_road(map, car))
		elif turning:
			break
	t.check(turning and not car.is_turning(), "driving %s it turns and comes out" % way)
	t.check(off_the_road == 0, "driving %s its body keeps to the road (%d frames off it)" % [way, off_the_road])
	var stands := PackedVector2Array([car.position, car.heading()])
	free_crowd(crowd)
	return stands

static func _is_on_the_road(map: CityMap, car: CrowdAgent) -> bool:
	var nose := car.heading()
	var side := Vector2(-nose.y, nose.x)
	for along: float in [-26.0, -13.0, 0.0, 13.0, 26.0]:
		for across: float in [-14.0, 0.0, 14.0]:
			if not Tile.is_road(map.tile_at(map.world_to_tile(car.position + nose * along + side * across))):
				return false
	return true

## **From every way into a junction a car turns into each arm, onto the lane that drives that way**, the far one over a
## road three tiles wide included.
func _test_a_car_turns_into_each_arm(t: TestRunner) -> void:
	# Where each lane out of the junction runs: down 1048, up 1096, west 1424, east 1456.
	var lines: Dictionary[Vector2, float] = {Vector2.DOWN: 1048.0, Vector2.UP: 1096.0, Vector2.LEFT: 1424.0,
			Vector2.RIGHT: 1456.0}
	for way: Vector2 in ARMS:
		for out: Vector2 in ARMS:
			if out == way or out == -way:
				continue
			var stands := _turned_out_by(t, way, [out])
			var across := stands[0].x if out.x == 0.0 else stands[0].y
			t.check(stands[1].is_equal_approx(out) and absf(across - lines[out]) < 0.5,
					"driving %s and turning %s it comes out in that lane, at %.1f: it is at %.1f, heading %s"
					% [way, out, lines[out], across, stands[1]])

## With every arm shut a car turns round in the box, into the lane back.
func _test_a_car_turns_round_in_the_box(t: TestRunner) -> void:
	var back: Dictionary[Vector2, float] = {Vector2.DOWN: 1096.0, Vector2.UP: 1048.0, Vector2.RIGHT: 1424.0,
			Vector2.LEFT: 1456.0}
	for way: Vector2 in ARMS:
		var stands := _turned_out_by(t, way, [])
		var across := stands[0].x if way.x == 0.0 else stands[0].y
		t.check(stands[1].is_equal_approx(-way) and absf(across - back[way]) < 0.5,
				"driving %s it comes back in the other lane, at %.1f: it is at %.1f, heading %s"
				% [way, back[way], across, stands[1]])

## **A car that has the box first drives on through it past the spot a turn has booked there**, and the turning car
## follows. A car going down sees its way shut 256px off, so it books its turn with 64 still to go to a box 192px
## deep, and waits for whoever is crossing: a car that stopped behind the booking would hold the box against it.
func _test_a_car_in_the_box_drives_on_past_a_booked_landing(t: TestRunner) -> void:
	var map := _map()
	# The way on is shut, and the lane east by a body two tiles out of the box, which leaves the one west.
	map.hold_segment(ARMS[Vector2.DOWN], HeldStreets.Why.SEAL)
	map.obstruct_tiles(1, [Vector2i(39, 45)] as Array[Vector2i])
	var crowd := a_crowd(t, map)
	var turner := _a_car(crowd, Vector2(1048, 1216), Vector2.DOWN)
	# Going west in the lane the turn joins, in the box when the turn is booked and short of the spot, 1024.
	var crossing := _a_car(crowd, Vector2(1240, 1424), Vector2.LEFT)
	var booked_at := INF
	var turned := false
	for frame in 480:
		crowd.use_focus(FakeCrowdFocus.new(turner.position))
		crowd.step(STEP)
		if booked_at == INF and turner.is_turning():
			booked_at = crossing.position.x
		turned = turned or (booked_at != INF and not turner.is_turning())
	t.check(booked_at > 1024.0 + 26.0 and booked_at < 1184.0 + 26.0,
			"fixture: the crossing car is in the box and short of the spot when it is booked, at %.0f" % booked_at)
	t.check(crossing.position.x < 960.0, "it drives on out of the box: it is at %.0f" % crossing.position.x)
	t.check(turned, "and the turning car takes the box after it: it is at %s" % turner.position)
	free_crowd(crowd)
