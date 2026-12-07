extends RefCounted
## `FarSidewalk`: the street across a point of her way. A street is laid on a stand-in map (sidewalk,
## carriageway, sidewalk across it), the events are a stand-in that holds the bodies set on it, and the
## crossing search is the real `NearestCrossing` over the stand-in map, a plain search.

## Events that hold a body wherever one is stood, and answer the far stretch from them.
class _Events extends EventManager:
	var _bodies: Array[Vector2] = []

	func stand_a_body(at: Vector2) -> void:
		_bodies.append(at)

	## Overrides EventManager.has_a_body_on.
	func has_a_body_on(stretch: Rect2) -> bool:
		for body in _bodies:
			if stretch.has_point(body):
				return true
		return false

func run(t: TestRunner) -> void:
	_test_her_lanes_and_the_far_ones_are_read_off_the_street(t)
	_test_the_lane_a_careful_pass_walks_is_the_furthest_from_the_thing(t)
	_test_room_is_the_widest_gap_beside_a_body(t)
	_test_a_point_on_no_sidewalk_has_no_lanes(t)
	_test_her_stretch_runs_along_the_street(t)
	_test_crossing_is_an_answer_only_with_the_far_side_open_and_a_crosswalk_near(t)

func _street() -> FakeStreetMap:
	var map := FakeStreetMap.new()
	map.lay_a_street(Vector2i(CityMap.period(), CityMap.period() + 6), 16, true)
	return map

## The middle of her two lanes on the street's left sidewalk, ten tiles down it.
func _her_line() -> Vector2:
	return Vector2(float(CityMap.period() + 1) * Tuning.TILE_SIZE,
			float(CityMap.period() + 10) * Tuning.TILE_SIZE)

func _test_her_lanes_and_the_far_ones_are_read_off_the_street(t: TestRunner) -> void:
	var map := _street()
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	t.check(street.is_on_a_sidewalk(), "the middle of two sidewalk lanes is on a sidewalk")
	t.check(street.has_a_far_side(), "and the street has a far side across its carriageway")
	var far := street.farthest_far_lane_from(_her_line() + Vector2(-16.0, 0.0))
	t.close_to(far.x - _her_line().x, 144.0, "the far sidewalk's furthest lane from a thing on her left lane is 144 px across")

func _test_the_lane_a_careful_pass_walks_is_the_furthest_from_the_thing(t: TestRunner) -> void:
	var map := _street()
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	var thing := _her_line() + Vector2(-16.0, 40.0)
	t.close_to(street.farthest_lane_from(thing).x - _her_line().x, 16.0, "a thing in her left lane leaves the right lane to walk")
	var on_the_right := _her_line() + Vector2(16.0, 40.0)
	t.close_to(street.farthest_lane_from(on_the_right).x - _her_line().x, -16.0, "and the other way round")

func _test_room_is_the_widest_gap_beside_a_body(t: TestRunner) -> void:
	var map := _street()
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	var lane := _her_line() + Vector2(-16.0, 0.0)
	t.close_to(street.room_beside(lane, 24.0), 24.0, "a body 24 px each side of the middle of a lane leaves 24 px: less than her own width")
	t.check(street.room_beside(lane, 24.0) < SeenThings.ROOM, "so it shuts her sidewalk")
	t.check(street.room_beside(lane, 8.0) >= SeenThings.ROOM, "a narrower body leaves her room")
	t.close_to(street.room_beside(_her_line(), 0.0), 32.0, "a point in the middle leaves a lane each side")

func _test_a_point_on_no_sidewalk_has_no_lanes(t: TestRunner) -> void:
	var map := _street()
	var on_the_road := Vector2(float(CityMap.period() + 3) * Tuning.TILE_SIZE, _her_line().y)
	var street := FarSidewalk.new(map, on_the_road, Vector2.DOWN)
	t.check(not street.is_on_a_sidewalk(), "the middle of the carriageway is on no sidewalk")
	t.close_to(street.room_beside(on_the_road, 0.0), 0.0, "and leaves no room beside anything")
	t.check(street.farthest_lane_from(Vector2.ZERO) == on_the_road, "the point itself stands in for the lane")

func _test_her_stretch_runs_along_the_street(t: TestRunner) -> void:
	var map := _street()
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	var hers := street.her_stretch(320.0)
	t.close_to(hers.size.x, 64.0, "her stretch is her two lanes wide")
	t.close_to(hers.size.y, 320.0, "and as long as it is asked")

func _test_crossing_is_an_answer_only_with_the_far_side_open_and_a_crosswalk_near(t: TestRunner) -> void:
	var map := _street()
	map.lay(Vector2i(CityMap.period() + 2, CityMap.period() + 8), GameEnums.TileType.CROSSING)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var crossings := NearestCrossing.new(map)
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	t.check(street.is_a_way_across(events, crossings, 320.0), "open across with a crosswalk near: crossing is an answer")
	events.stand_a_body(_her_line() + Vector2(112.0, 100.0))
	t.check(not street.is_a_way_across(events, crossings, 320.0), "a body on the far stretch: it is not")
	var shut := _street()
	shut.lay(Vector2i(CityMap.period() + 2, CityMap.period() + 8), GameEnums.TileType.CROSSING)
	shut.close(Vector2i(CityMap.period() + 4, CityMap.period() + 12))
	var bare := _Events.new(Shipped.rows(), EventSurroundings.new())
	t.check(not FarSidewalk.new(shut, _her_line(), Vector2.DOWN).is_a_way_across(bare, NearestCrossing.new(shut), 320.0),
			"a closed tile on the far stretch: it is not")
	var none := NearestCrossing.new(_street())
	t.check(not street.is_a_way_across(bare, none, 320.0), "with no crosswalk within ten tiles there is nothing to cross by")
	events.free()
	bare.free()
