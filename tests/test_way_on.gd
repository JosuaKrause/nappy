extends RefCounted
## `WayOn`: the next leg of a route worked out as it goes. A row of the road drives from junction box
## to junction box, straight on where the street beyond the next box is a through road and otherwise
## round the corner in that box, away from her first, or by a way out it is asked for
## (`leg_out_by()`); a row on foot walks straight on; and one reading says how a car drives a
## stretch, round a body in its lane by the other lane, or that it may not (`driven()`).
##
## On a hand-drawn lattice of three by three junction boxes, laid as every city's streets are
## (`StreetLayout.lay()`), with a real `ThroughRoads` and the map's own navigator: both are pure
## functions of the map the legs are asked against, and a fake of either would only restate the
## lattice the test draws. The day's rule is a function the test hands in.

const TILE := Tuning.TILE_SIZE

var _patrol := Shipped.rows().by_id("police_patrol").as_sent_ahead()
var _convoy := Shipped.rows().by_id("military_convoy").as_sent_ahead()
var _walker := Shipped.rows().by_id("dog_walker").as_sent_ahead()

func run(t: TestRunner) -> void:
	_test_straight_on_to_the_far_edge_of_the_next_box(t)
	_test_a_turn_in_the_next_box_away_from_her(t)
	_test_a_leg_out_of_the_next_box_by_a_given_way(t)
	_test_a_closed_street_has_no_leg_and_a_stub_goes_on(t)
	_test_a_body_straight_on_takes_the_turn(t)
	_test_a_body_past_the_box_straight_on_takes_the_turn(t)
	_test_the_days_rule_asks_a_live_leg_and_not_a_leaving_one(t)
	_test_what_a_car_may_drive(t)
	_test_a_car_drives_round_a_body_in_its_lane(t)
	_test_a_long_one_goes_round_nothing(t)
	_test_a_car_takes_the_other_lane_of_a_road_of_three(t)
	_test_a_corner_is_a_circle_on_the_ground(t)
	_test_a_car_keeps_its_nose_off_the_far_curb_round_a_corner(t)
	_test_a_row_on_foot_walks_straight_on(t)
	_test_a_leg_on_foot_is_a_block_and_the_street_it_crosses(t)
	_test_a_car_drives_to_the_far_edge_of_the_street_it_crosses(t)
	_test_the_box_ahead_of_a_car_is_of_the_streets_that_cross_its_own(t)
	_test_the_turn_away_from_her_is_measured_from_the_boxs_own_middle(t)
	_test_a_sweep_answers_every_ask_as_the_ask_alone(t)
	_test_a_sweep_keeps_one_row_from_another(t)

## The three by three lattice, its streets laid with no main road and no precinct, on streets of square
## tiles (`Lattices.square_tiles()`), which the places the cases write out are worked out on.
static func _lattice() -> CityMap:
	return _laid(Lattices.square_tiles(), 3)

## The way on over `map` as it stands now.
static func _way_on(map: CityMap) -> WayOn:
	return WayOn.new(map, Navigator.new(map), ThroughRoads.over(map, Mover.vehicle()))

## `boxes` by `boxes` junction boxes of streets seven tiles wide up the screen and six across it, laid as the
## game's are.
static func _seven_up_six_across(boxes := 3) -> CityMap:
	return _laid(Lattices.seven_up_six_across(8, 2), boxes)

## `boxes` by `boxes` junction boxes of `lattice`, its streets laid as the game's are.
static func _laid(lattice: StreetLattice, boxes: int) -> CityMap:
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i.ONE * (boxes - 1)).end)
	map.index_posts()
	StreetLayout.lay(map)
	return map

## The centre of the lane of corridor `index` that drives `direction` (a unit along one axis), on `_lattice()`'s
## streets.
static func _lane(index: int, direction: Vector2i) -> float:
	return _lane_of(Lattices.square_tiles(), index, direction)

## The same on `lattice`.
static func _lane_of(lattice: StreetLattice, index: int, direction: Vector2i) -> float:
	var street := lattice.streets(direction.y != 0)
	return CrowdLanes.lane_centre(street, index, CrowdLanes.road_lane(street, float(direction.x + direction.y)))

## Closes both lanes of the stretch leaving `box` `toward`, a tile into it.
static func _close(map: CityMap, box: Vector2i, toward: Vector2i) -> void:
	var closed := map.closed_tile_set().duplicate()
	var stretch := map.lattice().street_rect(box, toward.x != 0)
	for lane: int in map.lattice().streets(toward.y != 0).road_lanes():
		closed[stretch.position + (Vector2i(lane, 2) if toward.y != 0 else Vector2i(2, lane))] = true
	map.close_streets([FakeClosure.over_set(closed)] as Array[RoadClosure])

## Whether every point of `leg`, every half tile, stands on carriageway.
static func _on_carriageway(map: CityMap, leg: PackedVector2Array) -> bool:
	for i in range(1, leg.size()):
		for k in 9:
			if not map.is_carriageway(map.world_to_tile(leg[i - 1].lerp(leg[i], k / 8.0))):
				return false
	return true

## Southbound down the middle street, before the middle box and from inside the box above it, and
## northbound from inside the bottom box: the leg runs straight through the next box to its far edge,
## in its own lane.
func _test_straight_on_to_the_far_edge_of_the_next_box(t: TestRunner) -> void:
	var way_on := _way_on(_lattice())
	var south := _lane(1, Vector2i.DOWN)
	for at: Vector2 in [Vector2(south, 9.5 * TILE), Vector2(south, 3.5 * TILE)]:
		var leg := way_on.next_leg(_patrol, at, Vector2.DOWN, Vector2.INF)
		t.check(leg.size() == 2 and leg[0] == at
				and leg[1].is_equal_approx(Vector2(south, 20.0 * TILE)),
				"southbound from %s, straight on to the middle box's far edge: %s" % [at, leg])
	var north := _lane(1, Vector2i.UP)
	var from := Vector2(north, 30.5 * TILE)
	var up := way_on.next_leg(_patrol, from, Vector2.UP, Vector2.INF)
	t.check(up.size() == 2 and up[1].is_equal_approx(Vector2(north, 14.0 * TILE)),
			"northbound from inside the bottom box, straight on to the middle box's far edge: %s" % up)

## With the street past the middle box closed, a car coming to it turns in it, away from her: west
## with her east of the box, east with her west of it, into the lane that drives that way, to the
## box's edge, by an arc that stays on carriageway. The same eastbound, with the street east of the
## middle box closed: south with her north, north with her south.
func _test_a_turn_in_the_next_box_away_from_her(t: TestRunner) -> void:
	var south_closed := _lattice()
	_close(south_closed, Vector2i(1, 1), Vector2i.DOWN)
	var east_closed := _lattice()
	_close(east_closed, Vector2i(1, 1), Vector2i.RIGHT)
	var centre := Vector2(17.0, 17.0) * TILE
	var southbound := Vector2(_lane(1, Vector2i.DOWN), 9.5 * TILE)
	var eastbound := Vector2(9.5 * TILE, _lane(1, Vector2i.RIGHT))
	var cases: Array[Array] = [
		[southbound, Vector2.DOWN, Vector2.RIGHT, Vector2(14.0 * TILE, _lane(1, Vector2i.LEFT))],
		[southbound, Vector2.DOWN, Vector2.LEFT, Vector2(20.0 * TILE, _lane(1, Vector2i.RIGHT))],
		[eastbound, Vector2.RIGHT, Vector2.UP, Vector2(_lane(1, Vector2i.DOWN), 20.0 * TILE)],
		[eastbound, Vector2.RIGHT, Vector2.DOWN, Vector2(_lane(1, Vector2i.UP), 14.0 * TILE)]]
	for case: Array in cases:
		var at: Vector2 = case[0]
		var heading: Vector2 = case[1]
		var her: Vector2 = centre + (case[2] as Vector2) * 8.0 * TILE
		var ends: Vector2 = case[3]
		var map := south_closed if heading == Vector2.DOWN else east_closed
		var way_on := _way_on(map)
		var leg := way_on.next_leg(_patrol, at, heading, her)
		t.check(leg.size() > 3 and leg[leg.size() - 1].is_equal_approx(ends),
				"driving %s with her %s of the box, it turns away from her to %s: %s"
				% [heading, case[2], ends, leg])
		t.check(_on_carriageway(map, leg) and way_on.driven(_patrol, leg) == leg,
				"and the turn stays on carriageway")

## **A leg out of the next box by a given way** (`leg_out_by()`): southbound down the middle street on
## the open lattice, where `next_leg()` goes straight on, the leg asked out by the east turns east and
## the one asked out by the west turns west, each to the box's edge in its lane; asked out by a way
## that is closed, it has none.
func _test_a_leg_out_of_the_next_box_by_a_given_way(t: TestRunner) -> void:
	var open := _way_on(_lattice())
	var southbound := Vector2(_lane(1, Vector2i.DOWN), 9.5 * TILE)
	var her := Vector2(17.0, 30.0) * TILE
	var straight := open.next_leg(_patrol, southbound, Vector2.DOWN, her)
	var east := open.leg_out_by(_patrol, southbound, Vector2.DOWN, Vector2.RIGHT, her)
	var west := open.leg_out_by(_patrol, southbound, Vector2.DOWN, Vector2.LEFT, her)
	t.check(straight.size() == 2 and east.size() > 3 and west.size() > 3
			and east[east.size() - 1].is_equal_approx(Vector2(20.0 * TILE, _lane(1, Vector2i.RIGHT)))
			and west[west.size() - 1].is_equal_approx(Vector2(14.0 * TILE, _lane(1, Vector2i.LEFT))),
			"where the next leg goes straight on, the leg out by the east turns east and by the west "
			+ "turns west (%s, %s)" % [east, west])
	var east_closed := _lattice()
	_close(east_closed, Vector2i(1, 1), Vector2i.RIGHT)
	t.check(_way_on(east_closed).leg_out_by(_patrol, southbound, Vector2.DOWN, Vector2.RIGHT,
			her).is_empty(), "and out by a closed way it has none")

## On the closed stretch itself, short of the closure, a car cannot drive to the next box and has no
## leg. On a stub that drives into the through roads (the north-west box's street south closed, so
## its street east is left a stub the survey drops, though every tile of it is a car's), a car driving
## east goes on straight through the next box, since nothing is asked of the stretch it is on but
## that it drives it clear.
func _test_a_closed_street_has_no_leg_and_a_stub_goes_on(t: TestRunner) -> void:
	var map := _lattice()
	_close(map, Vector2i(1, 1), Vector2i.DOWN)
	var leg := _way_on(map).next_leg(_patrol, Vector2(_lane(1, Vector2i.DOWN), 21.5 * TILE),
			Vector2.DOWN, Vector2.INF)
	t.check(leg.is_empty(), "on a closed street short of the closure there is no leg: %s" % leg)
	var stubbed := _lattice()
	_close(stubbed, Vector2i(0, 0), Vector2i.DOWN)
	var east := _lane(0, Vector2i.RIGHT)
	var on := _way_on(stubbed).next_leg(_patrol, Vector2(9.5 * TILE, east), Vector2.RIGHT,
			Vector2.INF)
	t.check(on.size() == 2 and on[1].is_equal_approx(Vector2(20.0 * TILE, east)),
			"on a stub into the through roads it goes on into them: %s" % on)

## A body put down after the walk's through roads were worked out, across both lanes in the far half
## of the next box: straight on is refused, as `driven()` asks each leg of the ground, and it turns
## away from her instead.
func _test_a_body_straight_on_takes_the_turn(t: TestRunner) -> void:
	var map := _lattice()
	var way_on := _way_on(map)
	var at := Vector2(_lane(1, Vector2i.DOWN), 9.5 * TILE)
	var her := Vector2(25.0, 9.0) * TILE
	var clear := way_on.next_leg(_patrol, at, Vector2.DOWN, her)
	var body: Array[Vector2i] = [map.world_to_tile(Vector2(at.x, 18.5 * TILE)),
			map.world_to_tile(Vector2(_lane(1, Vector2i.UP), 18.5 * TILE))]
	map.obstruct_tiles(1, body)
	var round := way_on.next_leg(_patrol, at, Vector2.DOWN, her)
	t.check(clear.size() == 2 and round.size() > 3
			and round[round.size() - 1].is_equal_approx(Vector2(14.0 * TILE,
			_lane(1, Vector2i.LEFT))),
			"straight on with the box clear (%s), round the corner away from her with a body on its "
			% clear + "lanes (%s)" % round)

## **A way out is taken where the leg after it goes on too**: a body put down across both lanes of
## the street past the middle box, a few tiles beyond the box's far edge (as a seal stands across a
## street off the escape's walk once it streams in), leaves the leg straight through the box clear,
## though nothing can drive on past the body. It turns in the box away from her instead; and asked to
## go straight on out of the box (`leg_out_by()`), where it has no way out that goes on, it gives the
## leg that drives clear.
func _test_a_body_past_the_box_straight_on_takes_the_turn(t: TestRunner) -> void:
	var map := _lattice()
	var way_on := _way_on(map)
	var at := Vector2(_lane(1, Vector2i.DOWN), 9.5 * TILE)
	var her := Vector2(25.0, 9.0) * TILE
	var body: Array[Vector2i] = [map.world_to_tile(Vector2(at.x, 23.5 * TILE)),
			map.world_to_tile(Vector2(_lane(1, Vector2i.UP), 23.5 * TILE))]
	map.obstruct_tiles(1, body)
	var round := way_on.next_leg(_patrol, at, Vector2.DOWN, her)
	t.check(round.size() > 3 and round[round.size() - 1].is_equal_approx(Vector2(14.0 * TILE,
			_lane(1, Vector2i.LEFT))),
			"with a body across the street past the box, round the corner away from her (%s)"
			% round)
	var straight := way_on.leg_out_by(_patrol, at, Vector2.DOWN, Vector2.DOWN, her)
	t.check(straight.size() == 2 and straight[1].is_equal_approx(Vector2(at.x, 20.0 * TILE)),
			"and asked straight on, the leg to the box's far edge that drives clear (%s)" % straight)

## A day's rule that refuses the leg straight on (a field kept clear over the street past the box,
## handed in as the director hands its own): a live row turns, and a row that is leaving, which the
## day does not ask, goes straight on.
func _test_the_days_rule_asks_a_live_leg_and_not_a_leaving_one(t: TestRunner) -> void:
	var way_on := _way_on(_lattice())
	var asked: Array[int] = [0]
	way_on.use_the_days_rule(func(leg: PackedVector2Array, _row: EventDef) -> bool:
		asked[0] += 1
		return leg[leg.size() - 1].y < 19.0 * TILE)
	var at := Vector2(_lane(1, Vector2i.DOWN), 9.5 * TILE)
	var live := way_on.next_leg(_patrol, at, Vector2.DOWN, Vector2.INF)
	var asked_live := asked[0]
	var leaving := way_on.leg_to_leave_by(_patrol, at, Vector2.DOWN, Vector2.INF)
	t.check(live.size() > 3 and asked_live > 1, "a live row is refused straight on and turns (%s)"
			% live)
	t.check(leaving.size() == 2 and asked[0] == asked_live,
			"and a leaving one goes straight on, the day not asked (%s)" % leaving)

## A car may drive a stretch of plain carriageway, and not over a precinct's paving, over a street a
## calm zone absorbed (park ground over both its lanes), into a closure, off the map or past a body.
func _test_what_a_car_may_drive(t: TestRunner) -> void:
	var south := _lane(0, Vector2i.DOWN)
	var leg := PackedVector2Array([Vector2(south, 7.5 * TILE), Vector2(south, 12.5 * TILE)])
	t.check(_way_on(_lattice()).driven(_patrol, leg) == leg, "plain carriageway is a car's")
	var paved := _lattice()
	paved.add_precinct(Vector4i(1, 0, 0, 0))
	StreetLayout.lay(paved)
	t.check(_way_on(paved).driven(_patrol, leg).is_empty(), "a precinct's paving is not")
	var park := _lattice()
	for lane: Vector2i in [Vector2i.DOWN, Vector2i.UP]:
		park.fill_rect(Rect2i(Vector2i(int(_lane(0, lane) / TILE), 10), Vector2i.ONE), GameEnums.TileType.PARK)
	for car: EventDef in [_patrol, _convoy]:
		t.check(_way_on(_lattice()).driven(car, leg) == leg
				and _way_on(park).driven(car, leg).is_empty(), "nor is a street a park took (%s)" % car.id())
	var closed := _lattice()
	closed.close_streets([FakeClosure.over_set({Vector2i(int(south / TILE), 10): true,
			Vector2i(int(_lane(0, Vector2i.UP) / TILE), 10): true})] as Array[RoadClosure])
	t.check(_way_on(closed).driven(_patrol, leg).is_empty(), "nor a closed street")
	var off := PackedVector2Array([Vector2(south, 30.5 * TILE), Vector2(south, 36.5 * TILE)])
	t.check(_way_on(_lattice()).driven(_patrol, off).is_empty(), "nor off the map")
	var bodied := _lattice()
	var way_on := _way_on(bodied)
	var body: Array[Vector2i] = [Vector2i(int(south / TILE), 10),
			Vector2i(int(_lane(0, Vector2i.UP) / TILE), 10)]
	bodied.obstruct_tiles(1, body)
	t.check(way_on.driven(_patrol, leg).is_empty(), "nor past a body across the road put down since")

## **Round a body in its lane by the street's other lane** (`driven()`), as a truck drives round
## the crater an explosion left in one lane: southbound down the west street, with a body on one
## tile of its own lane, the leg leaves its lane a tile before that tile, runs past it in the
## northbound lane and is back in its own a tile past it, ending where it was going. With the
## northbound lane's tile taken too, or with less than a tile of its own lane before the body to
## leave it in, it has none.
func _test_a_car_drives_round_a_body_in_its_lane(t: TestRunner) -> void:
	var map := _lattice()
	var way_on := _way_on(map)
	var south := _lane(0, Vector2i.DOWN)
	var north := _lane(0, Vector2i.UP)
	var leg := PackedVector2Array([Vector2(south, 7.5 * TILE), Vector2(south, 12.5 * TILE)])
	var hole: Array[Vector2i] = [Vector2i(int(south / TILE), 10)]
	map.obstruct_tiles(1, hole)
	var round := way_on.driven(_patrol, leg)
	t.check(round.size() == 6 and round[0] == leg[0] and round[5] == leg[1]
			and round[1].is_equal_approx(Vector2(south, 9.0 * TILE))
			and round[2].is_equal_approx(Vector2(north, 10.0 * TILE))
			and round[3].is_equal_approx(Vector2(north, 11.0 * TILE))
			and round[4].is_equal_approx(Vector2(south, 12.0 * TILE)),
			"round a body in its lane by the other lane, and back: %s" % round)
	var late := PackedVector2Array([Vector2(south, 9.5 * TILE), Vector2(south, 12.5 * TILE)])
	t.check(way_on.driven(_patrol, late).is_empty(),
			"none with under a tile of its lane before the body to leave it in")
	var beside: Array[Vector2i] = [Vector2i(int(north / TILE), 10)]
	map.obstruct_tiles(2, beside)
	t.check(way_on.driven(_patrol, leg).is_empty(), "and none with the other lane taken beside it")

## **The army truck is taken round no hole**: one in its lane refuses it the way where the patrol car goes round, one in the
## other lane is no matter, and it goes on by a way out of the next box that leads past none. A hole its turn at a box comes
## over, off the line of its middle, refuses it that turn. On the game's own streets, which its turns are laid for.
func _test_a_long_one_goes_round_nothing(t: TestRunner) -> void:
	var fresh := func() -> CityMap: return _laid(Lattices.game(), 5)
	var map: CityMap = fresh.call()
	var up := map.lattice().up()
	var lane := func(way: float) -> float: return CrowdLanes.lane_centre(up, 2, CrowdLanes.road_lane(up, way))
	var south: float = lane.call(1.0)
	var north: float = lane.call(-1.0)
	var box := Vector2i(2, 2)
	var middle := Vector2(JunctionBoxes.centre(up, box.x), JunctionBoxes.centre(map.lattice().across(), box.y))
	var leg := PackedVector2Array([Vector2(south, middle.y - 600.0), Vector2(south, middle.y - 200.0)])
	var hole := func(on: CityMap, at: Vector2) -> void: on.obstruct_tiles(1, [on.world_to_tile(at)] as Array[Vector2i])
	hole.call(map, Vector2(south, middle.y - 400.0))
	t.check(_way_on(map).driven(_convoy, leg).is_empty() and _way_on(map).driven(_patrol, leg).size() == 6,
			"a hole in its lane refuses the truck a way the patrol car takes round it")
	map = fresh.call()
	hole.call(map, Vector2(north, middle.y - 400.0))
	t.check(_way_on(map).driven(_convoy, leg) == leg, "one in the other lane is no matter")
	for vertical: bool in [true, false]:
		for way: float in [1.0, -1.0]:
			var street := up if vertical else map.lattice().across()
			var its_line := CrowdLanes.lane_centre(street, 2, CrowdLanes.road_lane(street, way))
			var others := CrowdLanes.lane_centre(street, 2, CrowdLanes.road_lane(street, -way))
			var along := (middle.y if vertical else middle.x) - 400.0
			var at := func(line: float, on: float) -> Vector2: return Vector2(line, along + on * way) if vertical else Vector2(along + on * way, line)
			var drives := PackedVector2Array([at.call(its_line, -200.0), at.call(its_line, 200.0)])
			var which := "on a street %s, driven %s" % ["up" if vertical else "across", "on" if way > 0.0 else "back"]
			map = fresh.call()
			hole.call(map, at.call(others, 0.0))
			t.check(_way_on(map).driven(_convoy, drives) == drives, "%s: past a hole in the other lane" % which)
			hole.call(map, at.call(its_line, 0.0))
			t.check(_way_on(map).driven(_convoy, drives).is_empty(), "%s: never round one in its own" % which)
	map = fresh.call()
	hole.call(map, leg[1] + Vector2(0.0, 40.0))
	t.check(_way_on(map).driven(_convoy, leg).is_empty() and _way_on(map).driven(_patrol, leg) == leg,
			"one just past the end of the way is under the truck's nose there")
	map = fresh.call()
	hole.call(map, Vector2(south, middle.y + 400.0))
	var on := _way_on(map).next_leg(_convoy, leg[0], Vector2.DOWN, Vector2.INF)
	t.check(on.size() > 2 and absf(on[-1].x - south) > 60.0, "with one past the next box it turns there (%s)" % [on.slice(-2)])
	map = fresh.call()
	var way_on := _way_on(map)
	var turn := way_on.leg_out_by(_convoy, leg[0], Vector2.DOWN, Vector2.LEFT, Vector2.INF)
	t.check(turn.size() > 2, "fixture: it turns right at the box")
	# The tiles under the corners of its body on its way round, but for those its middle goes over.
	var ground := _convoy.turns_on()
	var back := TrailingBack.new(map.lattice().ground_rule().drawn())
	var under_its_middle: Dictionary[Vector2i, bool] = {}
	var beside: Dictionary[Vector2i, bool] = {}
	for i in range(2, turn.size() - 1):
		var at := turn[i - 1].lerp(turn[i], 0.5)
		under_its_middle[map.world_to_tile(at)] = true
		for corner: Vector2 in [Vector2(0.9, 0.9), Vector2(0.9, -0.9), Vector2(-0.9, 0.9), Vector2(-0.9, -0.9)]:
			beside[map.world_to_tile(at + ground.place_in_it(back.facing(turn, i, turn[i - 1].distance_to(at)), corner))] = true
	var asked := 0
	var held := 0
	for tile: Vector2i in beside.keys():
		if under_its_middle.has(tile) or absf(map.tile_to_world(tile).x - south) < 40.0 or not map.is_carriageway(tile):
			continue
		asked += 1
		map.obstruct_tiles(1, [tile] as Array[Vector2i])
		held += int(way_on.leg_out_by(_convoy, leg[0], Vector2.DOWN, Vector2.LEFT, Vector2.INF).is_empty())
		map.release_obstruction(1)
	t.check(asked > 2 and held == asked, "a hole its body comes over in that turn refuses it (%d of %d)" % [held, asked])

## **On a road three tiles wide the way round is the other lane and not the tile beside**: down the first street up,
## whose lanes run along 88 and 136 from tile 2 and tile 4, round a body on tile 2, and round one that stands on the
## middle tile alone with its own middle in the lane (a disc of 12 at 102). With tile 4 taken too, or with the two
## lanes closed and the middle tile open, there is none: the middle tile is nobody's lane.
func _test_a_car_takes_the_other_lane_of_a_road_of_three(t: TestRunner) -> void:
	var leg := PackedVector2Array([Vector2(88, 7.5 * TILE), Vector2(88, 12.5 * TILE)])
	var round := PackedVector2Array([leg[0], Vector2(88, 9.0 * TILE), Vector2(136, 10.0 * TILE),
			Vector2(136, 11.0 * TILE), Vector2(88, 12.0 * TILE), leg[1]])
	var map := _seven_up_six_across()
	t.check(_way_on(map).driven(_patrol, leg) == leg, "fixture: the lane is open")
	map.obstruct_tiles(1, [Vector2i(2, 10)] as Array[Vector2i])
	t.check(_way_on(map).driven(_patrol, leg) == round, "round a body on its lane's tile: %s"
			% [_way_on(map).driven(_patrol, leg)])
	map.obstruct_tiles(2, [Vector2i(4, 10)] as Array[Vector2i])
	t.check(_way_on(map).driven(_patrol, leg).is_empty(), "and none with the other lane's taken beside it")

	map = _seven_up_six_across()
	var disc := GroundShape.point(12.0)
	var at := Vector2(102.0, 10.5 * TILE)
	var shut := ShutLanes.new(map.lattice())
	shut.shut_by(disc, at, Vector2.RIGHT)
	map.obstruct_body(1, disc.tiles_under(TileGrid.even(), at), shut)
	t.check(not map.is_obstructed(Vector2i(2, 10)), "fixture: the body is on the middle tile alone")
	t.check(_way_on(map).driven(_patrol, leg) == round, "round a body beside its line: %s"
			% [_way_on(map).driven(_patrol, leg)])

	map = _seven_up_six_across()
	map.close_streets([FakeClosure.new([Vector2i(2, 10), Vector2i(4, 10)] as Array[Vector2i])] as Array[RoadClosure])
	t.check(_way_on(map).driven(_patrol, leg).is_empty(), "and none between two closed lanes")

## **A car rounds a corner on a circle of ground between the two lanes**: where it leaves its lane and where it has the
## other, at the second box of the player's streets, whose road up runs from 688 to 816, its lanes down 720 and up 784, and
## whose road across from 632 to 728, west along 656 and east along 704. Into the arm on its own side the circle is the
## streets' tightest, 32px of ground. Over the far lane it is one of 53.25: the half of the police car's
## length, 42.75px, is on the road running up before it begins, 730.75, or when it is done, 773.25, which leaves as much
## ground between the lanes. The crowd's car's, a little longer, is 51.75 (`tests/test_turns.gd`).
func _test_a_corner_is_a_circle_on_the_ground(t: TestRunner) -> void:
	for row: Array in [
			[Vector2.DOWN, Vector2.LEFT, Vector2(720, 635.424), Vector2(688, 656)],
			[Vector2.DOWN, Vector2.RIGHT, Vector2(720, 669.7603), Vector2(773.25, 704)],
			[Vector2.RIGHT, Vector2.DOWN, Vector2(688, 704), Vector2(720, 724.576)],
			[Vector2.RIGHT, Vector2.UP, Vector2(730.75, 704), Vector2(784, 669.7603)]]:
		var leg := _round_the_second_box(row[0], row[1])
		t.check(leg.size() > 4 and leg[1].distance_to(row[2]) < 0.01 and leg[leg.size() - 2].distance_to(row[3]) < 0.01,
				"driving %s and turning %s it leaves its lane at %s and has the other at %s: %s"
				% [row[0], row[1], row[2], row[3], leg])

## The leg of a patrol that drives `way` at the second box of both of the player's streets and leaves it by `out`.
func _round_the_second_box(way: Vector2, out: Vector2) -> PackedVector2Array:
	var map := _laid(Lattices.the_players_streets(), 3)
	var lane := _lane_of(map.lattice(), 1, Vector2i(way))
	# Six tiles short of the box it comes to, in its lane.
	var box := Rect2(map.lattice().box_rect(Vector2i.ONE)).get_center() * TILE
	var at := box - way * 9.0 * TILE
	return _way_on(map).leg_out_by(_patrol, Vector2(lane, at.y) if way.x == 0.0 else Vector2(at.x, lane), way, out,
			Vector2.INF)

## **The middle of its nose never goes past the far curb of the street it turns into**, where a precinct's paving can
## start: a point 24px of car ahead of its middle, along the piece of the leg it is on, at both ends of every piece.
## The body's corners are wider than that point and can pass the curb by a few px; the strike asks for her on the
## carriageway, so it touches no one. The curbs of the second box's roads are at 688 and 816, and at 632 and 728.
func _test_a_car_keeps_its_nose_off_the_far_curb_round_a_corner(t: TestRunner) -> void:
	var ways: Array[Vector2] = [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]
	var road := Rect2(688, 632, 128, 96)
	for way in ways:
		var curb := maxf(road.position.dot(way), road.end.dot(way))
		for out in ways:
			if out.dot(way) != 0.0:
				continue
			var leg := _round_the_second_box(way, out)
			var furthest := -INF
			for i in range(1, leg.size()):
				furthest = maxf(furthest, (leg[i] + (leg[i] - leg[i - 1]).normalized() * 24.0).dot(way))
			t.check(leg.size() > 4 and furthest <= curb,
					"driving %s and turning %s the middle of its nose comes to %.1f of %.1f" % [way, out, furthest, curb])

## A row on foot walks straight on down its sidewalk, a street and a box (fourteen tiles), through the
## box it comes to; stopped short of a body; with no leg where a building or the map's edge is under
## two tiles on; and the same leg asked twice.
func _test_a_row_on_foot_walks_straight_on(t: TestRunner) -> void:
	var map := _lattice()
	var way_on := _way_on(map)
	var at := Vector2(15.5, 7.5) * TILE
	var leg := way_on.next_leg(_walker, at, Vector2.DOWN, Vector2.INF)
	t.check(leg.size() == 2 and is_equal_approx(leg[1].y - at.y, 14.0 * TILE),
			"fourteen tiles straight on: %s" % leg)
	t.check(way_on.next_leg(_walker, at, Vector2.DOWN, Vector2.INF) == leg,
			"and the same leg asked again")
	t.check(way_on.next_leg(_walker, at, Vector2.LEFT, Vector2.INF).is_empty(),
			"a building a tile on leaves no leg")
	t.check(way_on.next_leg(_walker, Vector2(15.5, 32.5) * TILE, Vector2.DOWN,
			Vector2.INF).is_empty(), "nor the map's edge a tile on")
	var body: Array[Vector2i] = [Vector2i(15, 12)]
	map.obstruct_tiles(1, body)
	var short := way_on.next_leg(_walker, at, Vector2.DOWN, Vector2.INF)
	t.check(short.size() == 2 and short[1].y < 12.0 * TILE and short[1].y - at.y >= 2.0 * TILE,
			"a body on its way stops it short: %s" % short)

## **A leg on foot takes the streets that cross the one it walks**: with streets seven tiles wide up the
## screen and six across it, a walker going down passes a block and a street of six, and one going across
## a block and a street of seven.
func _test_a_leg_on_foot_is_a_block_and_the_street_it_crosses(t: TestRunner) -> void:
	var map := _seven_up_six_across()
	var lattice := map.lattice()
	var way_on := _way_on(map)
	var down := Vector2(lattice.up().start_of(1) + 0.5, 7.5) * TILE
	var leg := way_on.next_leg(_walker, down, Vector2.DOWN, Vector2.INF)
	t.check(leg.size() == 2 and is_equal_approx(leg[1].y - down.y, 14.0 * TILE),
			"down the screen, fourteen tiles: %s" % leg)
	var along := Vector2(8.5, lattice.across().start_of(1) + 0.5) * TILE
	leg = way_on.next_leg(_walker, along, Vector2.RIGHT, Vector2.INF)
	t.check(leg.size() == 2 and is_equal_approx(leg[1].x - along.x, 15.0 * TILE),
			"across it, fifteen: %s" % leg)

## **A car's leg ends at the far edge of the street it crosses, and a turn's at the far edge of the one it
## leaves**: with streets seven tiles wide up the screen and six across it, straight on and round the corner, each
## of the four ways a car drives, it leaves the box where that box ends on the side it goes out by.
func _test_a_car_drives_to_the_far_edge_of_the_street_it_crosses(t: TestRunner) -> void:
	var map := _seven_up_six_across()
	var lattice := map.lattice()
	var way_on := _way_on(map)
	var box := map.tile_rect_to_world(lattice.box_rect(Vector2i.ONE))
	for way: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT]:
		var lane := _lane_of(lattice, 1, way)
		var short := 3.0 * TILE
		var at := Vector2(lane, box.position.y - short if way.y > 0 else box.end.y + short) if way.y != 0 \
				else Vector2(box.position.x - short if way.x > 0 else box.end.x + short, lane)
		for out: Vector2i in [way, Vector2i(way.y, way.x), Vector2i(-way.y, -way.x)]:
			var leg := way_on.leg_out_by(_patrol, at, Vector2(way), Vector2(out), Vector2.INF)
			var out_lane := _lane_of(lattice, 1, out)
			var expected := Vector2(out_lane, box.end.y if out.y > 0 else box.position.y) if out.y != 0 \
					else Vector2(box.end.x if out.x > 0 else box.position.x, out_lane)
			t.check(not leg.is_empty() and leg[leg.size() - 1].is_equal_approx(expected),
					"driving %s and out by the %s it leaves the box at its edge, %s: %s" % [way, out, expected, leg])

## **The box a car comes to next is one of the streets that cross its own**: on the same streets, half a tile
## either side of each edge of the third box along, a car driving straight on leaves by the far edge of that box
## while it is short of it and of the one after it once it is in it, whichever way it drives. The other direction's
## boxes lie one and two tiles off these there, so a car that asked them would come to the wrong one.
func _test_the_box_ahead_of_a_car_is_of_the_streets_that_cross_its_own(t: TestRunner) -> void:
	var map := _seven_up_six_across(5)
	var lattice := map.lattice()
	var way_on := _way_on(map)
	for way: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT]:
		var crossing := lattice.cross_streets(way.y != 0)
		var lane := _lane_of(lattice, 2, way)
		var forward := way.x + way.y > 0
		for edge: float in [crossing.start_px(2), crossing.end_px(2)]:
			for off: float in [-0.5 * TILE, 0.5 * TILE]:
				var along := edge + off
				var next := 3 if forward else 1
				if along < crossing.start_px(2) if forward else along > crossing.end_px(2):
					next = 2
				var leaves := crossing.end_px(next) if forward else crossing.start_px(next)
				var at := Vector2(lane, along) if way.y != 0 else Vector2(along, lane)
				var expected := Vector2(lane, leaves) if way.y != 0 else Vector2(leaves, lane)
				var leg := way_on.next_leg(_patrol, at, Vector2(way), Vector2.INF)
				t.check(leg.size() == 2 and leg[1].is_equal_approx(expected),
						"driving %s from %s it leaves box %d at %s: %s" % [way, at / TILE, next, expected, leg])

## **The turn away from her is measured from the middle of the box it turns in**: on the same streets, the street
## straight on closed past the third box along, with her half a tile either side of that box's middle, a car turns to
## the side she is not on, whichever way it drives. The other direction's streets have their middles two and a half
## tiles off this one's there, so a car that measured by them would turn toward her on one side.
func _test_the_turn_away_from_her_is_measured_from_the_boxs_own_middle(t: TestRunner) -> void:
	for way: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT]:
		var map := _seven_up_six_across(5)
		var lattice := map.lattice()
		_close(map, Vector2i.ONE * 2 if way.x + way.y > 0 else Vector2i.ONE * 2 + way, way.abs())
		var way_on := _way_on(map)
		var middle := lattice.box_middle(Vector2i.ONE * 2) * TILE
		var lane := _lane_of(lattice, 2, way)
		var at := Vector2(lane, middle.y - way.y * 6.0 * TILE) if way.y != 0 \
				else Vector2(middle.x - way.x * 6.0 * TILE, lane)
		for side: Vector2 in [Vector2(way).orthogonal(), -Vector2(way).orthogonal()]:
			var leg := way_on.next_leg(_patrol, at, Vector2(way), middle + side * 0.5 * TILE)
			t.check(not leg.is_empty() and (leg[leg.size() - 1] - middle).dot(side) < -TILE,
					"driving %s with her half a tile %s of the box's middle, it turns away from her: %s"
					% [way, side, leg])

## **A sweep (`begin_a_sweep()`) gives every answer the ask alone gives**, asked twice so the second is
## what the sweep remembered. On the lattice clear, with a body in a lane, a body across both lanes
## in the box's far half, a closed street (straight on has no through road, so the turn she is on
## the side of matters), and a park where a street was, along the middle street's lanes and the
## cross street's, both ways, each point asked with her on either side of the next box's centre,
## with a day's rule that refuses the legs ending in the next box's far edge, and from the last
## point of each answer on (what a leg's own look-ahead asked a moment before): `next_leg()`,
## `leg_to_leave_by()` (which asks no rule) and the stretches a car drives. Each field of the sweep's
## keys is one of these asks' to hold: her side (the turn order), whether the day is asked, whether
## it is the look-ahead.
func _test_a_sweep_answers_every_ask_as_the_ask_alone(t: TestRunner) -> void:
	var convoy := Shipped.rows().by_id("military_convoy").as_sent_ahead()
	var south := _lane(1, Vector2i.DOWN)
	var north := _lane(1, Vector2i.UP)
	var maps: Array[CityMap] = []
	for scene in 6:
		var map := _lattice()
		match scene:
			1:
				map.obstruct_tiles(1, [Vector2i(int(south / TILE), 18)] as Array[Vector2i])
			2:
				map.obstruct_tiles(1, [Vector2i(int(south / TILE), 23),
						Vector2i(int(north / TILE), 23)] as Array[Vector2i])
				map.obstruct_tiles(2, [Vector2i(23, int(_lane(1, Vector2i.RIGHT) / TILE)),
						Vector2i(23, int(_lane(1, Vector2i.LEFT) / TILE))] as Array[Vector2i])
			3:
				_close(map, Vector2i(1, 1), Vector2i.DOWN)
			4:
				map.fill_rect(Rect2i(Vector2i(int(south / TILE), 14), Vector2i.ONE),
						GameEnums.TileType.PARK)
		maps.append(map)
	var refuses := func(leg: PackedVector2Array, _row: EventDef) -> bool:
		var end := leg[leg.size() - 1]
		return not (absf(end.y - 20.0 * TILE) < 1.0 or absf(end.x - 20.0 * TILE) < 1.0)
	var counts := {"asked": 0, "empty": 0, "differing": 0}
	for scene in maps.size():
		var map := maps[scene]
		var alone := _way_on(map)
		var swept := _way_on(map)
		if scene == 5:
			_seal_past_the_next_boxes_exits(map)
		alone.use_the_days_rule(refuses)
		swept.use_the_days_rule(refuses)
		swept.begin_a_sweep()
		for row: EventDef in [_patrol, convoy]:
			for heading: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:
				var vertical := heading.y != 0.0
				var lane := _lane(1, Vector2i(int(heading.x), int(heading.y)))
				for half in range(5, 60):
					var along := float(half) * 0.5 * TILE
					var at := Vector2(lane, along) if vertical else Vector2(along, lane)
					for side: float in [-6.0, 26.0]:
						var her := Vector2(side * TILE, along) if vertical \
								else Vector2(along, side * TILE)
						for again in 2:
							_ask_both(counts, alone, swept, row, at, heading, her)
					var stretch := PackedVector2Array([at, at + heading * 6.0 * TILE])
					counts["asked"] += 1
					if alone.driven(row, stretch) != swept.driven(row, stretch):
						counts["differing"] += 1
		swept.end_a_sweep()
	t.check(counts["differing"] == 0, "a sweep's answers are the ask alone's (%d of %d differ)"
			% [counts["differing"], counts["asked"]])
	t.check(counts["empty"] > 0 and counts["empty"] < counts["asked"],
			"and the asks have both answers to differ on (%d of %d empty)"
			% [counts["empty"], counts["asked"]])

## Bodies across both lanes of the way up out of the corner box on each middle street, at its far
## edge, put down after the walk's through roads were worked out as the escape's seals are. A leg
## through the middle box drives, and so does the leg out of the next box by the turn first taken
## with her on one side, but that one has no way on: the first leg that drives from a point is not the
## first that goes on, which is what the look-ahead `_down_the_road()` asks one leg further for.
func _seal_past_the_next_boxes_exits(map: CityMap) -> void:
	var tiles: Array[Vector2i] = []
	for toward: Vector2i in [Vector2i.UP, Vector2i.DOWN]:
		tiles.append(Vector2i(int(_lane(0, toward) / TILE), Lattices.across().start_of(2)))
	for toward: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
		tiles.append(Vector2i(Lattices.up().start_of(2), int(_lane(0, toward) / TILE)))
	map.obstruct_tiles(3, tiles)

## The legs of `next_leg()` and `leg_to_leave_by()` from `at` and, from the last point of each answer,
## on; each asked of `alone` and of `swept`, the differing ones counted in `counts`.
func _ask_both(counts: Dictionary, alone: WayOn, swept: WayOn, row: EventDef, at: Vector2,
		heading: Vector2, her: Vector2) -> void:
	var first := alone.next_leg(row, at, heading, her)
	var pairs: Array[Array] = [
		[first, swept.next_leg(row, at, heading, her)],
		[alone.leg_to_leave_by(row, at, heading, her), swept.leg_to_leave_by(row, at, heading, her)]]
	var answers: Array[PackedVector2Array] = [first, alone.leg_to_leave_by(row, at, heading, her)]
	for leg in answers:
		if leg.size() < 2:
			continue
		var end := leg[leg.size() - 1]
		var going := (end - leg[leg.size() - 2]).normalized()
		pairs.append([alone.next_leg(row, end, going, her), swept.next_leg(row, end, going, her)])
	for pair: Array in pairs:
		counts["asked"] += 1
		if (pair[0] as PackedVector2Array).is_empty():
			counts["empty"] += 1
		if pair[0] != pair[1]:
			counts["differing"] += 1

## **A sweep keeps one row's answers from another's** (`driven()`, asked by a car and by a man on
## foot over the same turning path): a soft seal on a carriageway tile stops the man and not the car.
## One seal is on the straight stretch before the turn, one on the arc and what follows; a car's
## answer is not the man's, whichever is asked first in the sweep.
func _test_a_sweep_keeps_one_row_from_another(t: TestRunner) -> void:
	var at := Vector2(_lane(1, Vector2i.DOWN), 9.5 * TILE)
	var her := Vector2(25.0, 9.0) * TILE
	var turning := _way_on(_lattice()).leg_out_by(_patrol, at, Vector2.DOWN, Vector2.RIGHT, her)
	t.check(turning.size() > 3, "a turning path to drive: %s" % turning)
	var differing := 0
	var asked := 0
	var man_stopped := 0
	# One seal across both lanes before the turn (so the man cannot swerve round it by the other lane,
	# and drives the straight stretch the car found whole), one on the arc.
	var before: Array[Vector2] = [turning[0] + Vector2.DOWN * 3.0 * TILE,
			turning[0] + Vector2.DOWN * 3.0 * TILE + Vector2.RIGHT * (_lane(1, Vector2i.UP) - _lane(1, Vector2i.DOWN))]
	var seals: Array[Array] = [before, [turning[turning.size() - 2]]]
	for sealed: Array in seals:
		for car_first: bool in [true, false]:
			var map := _lattice()
			for point: Vector2 in sealed:
				map.seal_soft_tile(map.world_to_tile(point))
			var alone := _way_on(map)
			var swept := _way_on(map)
			swept.begin_a_sweep()
			var order: Array[EventDef] = [_patrol, _walker]
			if not car_first:
				order.reverse()
			for row in order:
				for again in 2:
					asked += 1
					var by_itself := alone.driven(row, turning)
					if row == _walker and by_itself.is_empty():
						man_stopped += 1
					if by_itself != swept.driven(row, turning):
						differing += 1
			swept.end_a_sweep()
	t.check(differing == 0, "a car's answer is not a man's in a sweep (%d of %d differ)"
			% [differing, asked])
	t.check(man_stopped > 0, "and a seal stops the man (%d times)" % man_stopped)
