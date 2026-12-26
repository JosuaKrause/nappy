extends RefCounted
## `TrafficIndex`: where the cars are, lane by lane, and which junction boxes cars hold, as the
## crowd rebuilds it once a frame and as the cars placed since that rebuild add to it. What a car
## does with the answers (turning into a lane, recycling, joining a queue) is `CarStrategy`'s and
## `LaneMover`'s; the lanes and boxes here are plain keys and numbers handed in by the test.

const LANE := 7
const OTHER_LANE := 9
const CLEARANCE := 66.0

func run(t: TestRunner) -> void:
	_test_room_is_asked_of_a_lane_on_both_sides_of_a_car(t)
	_test_a_claim_takes_a_place_until_the_next_rebuild(t)
	_test_a_claim_is_for_its_own_lane(t)
	_test_giving_back_drops_the_nearest_claim_only(t)
	_test_the_rearmost_car_is_the_smallest_position(t)
	_test_the_next_car_ahead_is_the_nearest_larger_position(t)
	_test_a_box_is_held_across_by_the_crossing_axis_only(t)
	_test_a_hold_taken_since_the_rebuild_is_seen(t)
	_test_the_negotiations_tally_is_copied(t)

func _an_index_with(cars: Array[float]) -> TrafficIndex:
	var index := TrafficIndex.new()
	var positions := PackedFloat32Array(cars)
	index.rebuild({LANE: positions})
	return index

func _test_room_is_asked_of_a_lane_on_both_sides_of_a_car(t: TestRunner) -> void:
	var index := _an_index_with([100.0])
	t.check(index.room_at(LANE, 100.0 + CLEARANCE, CLEARANCE), "a clearance ahead of a car is room")
	t.check(index.room_at(LANE, 100.0 - CLEARANCE, CLEARANCE), "and a clearance behind it")
	t.check(not index.room_at(LANE, 100.0 + CLEARANCE - 1.0, CLEARANCE), "less than that ahead is not")
	t.check(not index.room_at(LANE, 100.0 - CLEARANCE + 1.0, CLEARANCE), "nor less behind")
	t.check(index.room_at(OTHER_LANE, 100.0, CLEARANCE), "a lane nobody is in has room anywhere")

## A car placed after the frame's rebuild is seen by the next placement of the same frame, and only
## until the following rebuild, which replaces the lot.
func _test_a_claim_takes_a_place_until_the_next_rebuild(t: TestRunner) -> void:
	var index := _an_index_with([])
	t.check(index.room_at(LANE, 500.0, CLEARANCE), "the lane is empty before the claim")
	index.claim(LANE, 500.0)
	t.check(not index.room_at(LANE, 500.0, CLEARANCE), "a claimed place has no room")
	t.check(not index.room_at(LANE, 500.0 + CLEARANCE - 1.0, CLEARANCE),
			"nor the road a clearance either side of it")
	t.check(index.room_at(LANE, 500.0 + CLEARANCE, CLEARANCE), "while the road past that has")
	index.rebuild({})
	t.check(index.room_at(LANE, 500.0, CLEARANCE), "and the next rebuild forgets the claim")
	var busy := _an_index_with([100.0])
	busy.claim(LANE, 300.0)
	t.check(not busy.room_at(LANE, 300.0, CLEARANCE) and not busy.room_at(LANE, 100.0, CLEARANCE),
			"a claim in a lane that has cars sits beside them")

func _test_a_claim_is_for_its_own_lane(t: TestRunner) -> void:
	var index := _an_index_with([])
	index.claim(LANE, 500.0)
	t.check(index.room_at(OTHER_LANE, 500.0, CLEARANCE), "another lane's room is not taken by it")

## A turning car books its landing every frame and hands the booking back when it lands: the entry
## nearest the point goes, and a second booking a hair from it stays.
func _test_giving_back_drops_the_nearest_claim_only(t: TestRunner) -> void:
	var index := _an_index_with([])
	index.claim(LANE, 100.0)
	index.claim(LANE, 400.0)
	index.give_back(LANE, 103.0)
	t.check(index.room_at(LANE, 100.0, CLEARANCE), "the booking nearest the point is dropped")
	t.check(not index.room_at(LANE, 400.0, CLEARANCE), "and another one stays")
	index.give_back(OTHER_LANE, 400.0)
	t.check(not index.room_at(LANE, 400.0, CLEARANCE), "a lane with nothing in it gives nothing back")

func _test_the_next_car_ahead_is_the_nearest_larger_position(t: TestRunner) -> void:
	var index := _an_index_with([300.0, -40.0, 120.0])
	t.close_to(index.next_ahead(LANE, 0.0), 120.0, "the next car ahead is the nearest one with a larger position", 0.001)
	t.close_to(index.next_ahead(LANE, 120.0), 300.0, "a car standing at the point is not ahead of it", 0.001)
	t.check(is_inf(index.next_ahead(LANE, 300.0)), "nobody is ahead of the first")
	t.check(is_inf(index.next_ahead(OTHER_LANE, 0.0)), "nor in an empty lane")

func _test_the_rearmost_car_is_the_smallest_position(t: TestRunner) -> void:
	var index := _an_index_with([300.0, -40.0, 120.0])
	t.close_to(index.rearmost(LANE), -40.0, "the rearmost car of a lane is the least position", 0.001)
	t.check(is_inf(index.rearmost(OTHER_LANE)), "an empty lane has none")
	index.claim(LANE, -200.0)
	t.close_to(index.rearmost(LANE), -200.0, "and a claim behind it is now the rearmost", 0.001)

## Axis 1 is the north-south arm and 2 the east-west one: a box is held across for a car on one axis
## when the other arm holds it, and a turning car holds both.
func _test_a_box_is_held_across_by_the_crossing_axis_only(t: TestRunner) -> void:
	var index := TrafficIndex.new()
	var here := Vector2i(2, 3)
	index.rebuild_boxes({here: 1, Vector2i(4, 4): 2, Vector2i(5, 5): 3})
	t.check(index.box_is_held_across(here, 2), "a box a north-south car holds is held across an east-west one")
	t.check(not index.box_is_held_across(here, 1), "and not across a car on its own arm")
	t.check(index.box_is_held_across(Vector2i(4, 4), 1) and not index.box_is_held_across(Vector2i(4, 4), 2),
			"the same the other way round")
	t.check(index.box_is_held_across(Vector2i(5, 5), 1) and index.box_is_held_across(Vector2i(5, 5), 2),
			"a box a turning car holds is held across both arms")
	t.check(not index.box_is_held_across(Vector2i(8, 8), 1), "a box nobody holds is held across nothing")

func _test_a_hold_taken_since_the_rebuild_is_seen(t: TestRunner) -> void:
	var index := TrafficIndex.new()
	var here := Vector2i(2, 3)
	index.rebuild_boxes({})
	t.check(not index.box_is_held_across(here, 2), "nobody holds the box after the rebuild")
	index.hold_box(here, 1)
	t.check(index.box_is_held_across(here, 2), "a car placed on the north-south arm holds it across the other")
	index.hold_box(here, 2)
	t.check(index.box_is_held_across(here, 1), "and one placed on the east-west arm after it")
	index.rebuild_boxes({})
	t.check(not index.box_is_held_across(here, 2), "a rebuild forgets the holds placed since")

## The tally the junction negotiation counted is its own: a hold made after the rebuild reaches the
## index and not the dictionary the negotiation goes on reading.
func _test_the_negotiations_tally_is_copied(t: TestRunner) -> void:
	var index := TrafficIndex.new()
	var tally := {Vector2i(2, 3): 1}
	index.rebuild_boxes(tally)
	index.hold_box(Vector2i(2, 3), 2)
	t.check(int(tally[Vector2i(2, 3)]) == 1, "a hold made after the rebuild leaves the negotiation's tally as it was")
