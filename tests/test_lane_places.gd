extends RefCounted
## `LanePlaces`: where along a lane one kind of the crowd may be put down, worked out once a day.
##
## What the table does with the answers is asked of a surveyor whose answers the case writes (`FakeSurveyor`), on the
## streets of `StreetMap.full()`, plain state. **The last two cases ask a real mover on that map**, for a car and for a
## walker: that a place handed out is one the mover's own placement takes is what the table is for, and it spans the two.

## The corridor of the lane the cases ask about, an ordinary street running up the screen.
const STREET := 3

var _map: CityMap
var _along: StreetSection

func run(t: TestRunner) -> void:
	_map = StreetMap.full()
	_along = _map.lattice().cross_streets(true)
	_test_a_shut_tile_parts_a_lane(t)
	_test_bounds_and_the_maps_edge_cut_it(t)
	_test_a_roll_falls_on_the_open_px_alone(t)
	_test_a_tile_is_asked_about_once_until_the_day_moves(t)
	_test_a_mover_takes_what_it_hands_out(t)
	_test_a_street_shut_today_has_no_place_for_a_car(t)

func _lane() -> LaneRun:
	return LaneRun.new(true, STREET, _map.lattice().streets(true).road_lanes()[0], 1.0)

func _surveyor(closed: Array[int] = []) -> FakeSurveyor:
	return FakeSurveyor.new(_map.world_size().y, closed)

func _test_a_shut_tile_parts_a_lane(t: TestRunner) -> void:
	var places := LanePlaces.new(_map, _surveyor([12, 13]))
	var found := places.stretches_within(_lane(), Vector2(_along.px_of(10), _along.px_of(20)))
	var expected: Array[Vector2] = [Vector2(_along.px_of(10), _along.px_of(12)), Vector2(_along.px_of(14), _along.px_of(20))]
	t.check(found == expected, "two shut tiles part the lane in the stretch before them and the one after (%s)" % [found])

func _test_bounds_and_the_maps_edge_cut_it(t: TestRunner) -> void:
	var places := LanePlaces.new(_map, _surveyor())
	var length := _map.world_size().y
	var cut: Array[Vector2] = [Vector2(505.0, 731.0)]
	t.check(places.stretches_within(_lane(), cut[0]) == cut, "an open lane is cut to the px asked for")
	var whole: Array[Vector2] = [Vector2(FakeSurveyor.ROOM, length - FakeSurveyor.ROOM)]
	t.check(places.stretches_within(_lane(), Vector2(-900.0, length + 900.0)) == whole,
			"and to the room a picture wants inside the map")
	t.check(places.stretches_within(_lane(), Vector2(-900.0, -100.0)).is_empty(), "off the map there is none")

func _test_a_roll_falls_on_the_open_px_alone(t: TestRunner) -> void:
	var places := LanePlaces.new(_map, _surveyor([12, 13]))
	var bounds := Vector2(_along.px_of(11), _along.px_of(17))
	var stretches := places.stretches_within(_lane(), bounds)
	var first := stretches[0].y - stretches[0].x
	var whole := first + stretches[1].y - stretches[1].x
	var on_the_first := 0
	var outside := 0
	for roll in 1000:
		var place := places.place_within(_lane(), bounds, float(roll) / 1000.0)
		var on := stretches.map(func(open: Vector2) -> bool: return place >= open.x and place < open.y)
		on_the_first += int(bool(on[0]))
		outside += int(not on.has(true))
	t.check(outside == 0, "every roll falls on an open px (%d did not)" % outside)
	t.close_to(float(on_the_first) / 1000.0, first / whole, "and on each stretch as often as it is long", 0.002)
	t.check(is_nan(places.place_within(_lane(), Vector2(_along.px_of(12), _along.px_of(14)), 0.5)),
			"where all is shut there is no place")

func _test_a_tile_is_asked_about_once_until_the_day_moves(t: TestRunner) -> void:
	var surveyor := _surveyor()
	var places := LanePlaces.new(_map, surveyor)
	var bounds := Vector2(_along.px_of(10) + 1.0, _along.px_of(20) - 1.0)
	places.stretches_within(_lane(), bounds)
	var asked := surveyor.asked()
	for again in 5:
		places.place_within(_lane(), bounds, 0.3)
	t.check(asked == 10 and surveyor.asked() == asked,
			"ten tiles are asked about once (%d, then %d)" % [asked, surveyor.asked()])
	surveyor.shut([15])
	_map.obstruct_tiles(1, [Vector2i(0, 0)])
	t.check(places.stretches_within(_lane(), bounds).size() == 2, "a body put down has them asked about again")
	surveyor.shut([])
	_map.release_obstruction(1)
	t.check(places.stretches_within(_lane(), bounds).size() == 1, "and so has one taken away")

## A real mover's table of a kind.
func _places_of(kind: LaneMover.Kind, field: CrowdField) -> LanePlaces:
	var surveyor := CrowdAgent.new()
	surveyor.take_a_survey(kind, _map, field)
	return LanePlaces.new(_map, surveyor)

## A body stands over the near half of the street, sidewalk and lane, in the block the bounds begin in. Along a car's lane
## and a walker's every place handed out is one a mover's own placement (`setup_at()`) takes, and none is on the body.
func _test_a_mover_takes_what_it_hands_out(t: TestRunner) -> void:
	var field := CrowdField.new(_map, _map.world_size() * 0.5)
	var street := _map.lattice().streets(true)
	var row := _along.end_of(3) + 6
	var body: Array[Vector2i] = []
	for offset in street.road_lanes()[0] + 1:
		body.append(Vector2i(street.start_of(STREET) + offset, row))
	_map.obstruct_tiles(1, body)
	var walks := street.sidewalk_lanes()
	for kind: LaneMover.Kind in [LaneMover.Kind.CAR, LaneMover.Kind.WALKER]:
		var is_car := kind == LaneMover.Kind.CAR
		var lane := _lane() if is_car else LaneRun.new(true, STREET, walks[0], 1.0)
		var across := CrowdLanes.lane_centre(street, STREET, lane.offset()) if is_car \
				else CrowdLanes.walker_lane_centre(street, STREET, lane.offset(), walks)
		var called := "car" if is_car else "walker"
		var places := _places_of(kind, field)
		var bounds := Vector2(_along.start_px(3), _along.end_px(5))
		var refused: Array[String] = []
		for roll in 60:
			var place := places.place_within(lane, bounds, float(roll) / 60.0)
			var mover := CrowdAgent.new()
			var problem := mover.setup_at(kind, _map, field, 1, lane.point(place, across), lane.heading(), -1.0)
			if not problem.is_empty():
				refused.append("%s at %.0f" % [problem, place])
			mover.free()
		t.check(refused.is_empty(), "a %s takes every place handed out (%s)" % [called, refused])
		t.check(places.stretches_within(lane, Vector2(_along.px_of(row), _along.px_of(row + 1))).is_empty()
				and not places.stretches_within(lane, bounds).is_empty(), "and none of a %s's is on the body" % called)
	_map.release_obstruction(1)

func _test_a_street_shut_today_has_no_place_for_a_car(t: TestRunner) -> void:
	var places := _places_of(LaneMover.Kind.CAR, CrowdField.new(_map, _map.world_size() * 0.5))
	var middle := _along.px_of(_along.block_middle(3))
	var here := Vector2(middle, middle + 1.0)
	t.check(places.stretches_within(_lane(), here).size() == 1, "a car may be put down in the middle of a block")
	var tile := Vector2i(_map.lattice().streets(true).start_of(STREET), _along.block_middle(3))
	_map.hold_segment(_map.street_network().segment_containing(tile).key(), HeldStreets.Why.CLOSURE)
	t.check(places.stretches_within(_lane(), here).is_empty(), "until that street is shut for the day")
	_map.clear_day_holds()
