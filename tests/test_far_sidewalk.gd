extends RefCounted
## `FarSidewalk`: the street across a point of her way. A street is laid on a stand-in map (sidewalk,
## carriageway, sidewalk across it), the events are a stand-in that holds the bodies set on it, and the
## crossing search is the real `NearestCrossing` over the stand-in map, a plain search.

## Events that hold the bodies set on them, and answer the ones centred on a stretch.
class _Events extends EventManager:
	var _bodies: Array[FakeEvent] = []
	var _loud: Array[FakeEvent] = []

	## Stands a thing in sight at `at` whose field is `rate` within `reach` of itself and nothing beyond.
	func stand_a_loud_thing(at: Vector2, rate: float, reach: float) -> void:
		var thing := FakeEvent.new()
		thing.body_at = at
		thing.loudest_rate = rate
		thing.loudest_reach = reach
		thing.heard = reach
		_loud.append(thing)

	## Overrides EventManager.rows_in_sight.
	func rows_in_sight() -> Array[EventInstance]:
		var found: Array[EventInstance] = []
		found.append_array(_loud)
		return found

	## Stands a solid body at `at`, `half_width` either side of its middle.
	func stand_a_body(at: Vector2, half_width: float) -> void:
		var body := FakeEvent.new()
		body.body_at = at
		body.solid = true
		body.solid_extent = half_width
		_bodies.append(body)

	## Overrides EventManager.bodies_centred_on.
	func bodies_centred_on(stretch: Rect2) -> Array[EventInstance]:
		var found: Array[EventInstance] = []
		for body in _bodies:
			if stretch.has_point(body.body_at):
				found.append(body)
		return found

	## Overrides EventManager._notification.
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			for body in _bodies:
				body.free()
			for thing in _loud:
				thing.free()

func run(t: TestRunner) -> void:
	_test_her_lanes_and_the_far_ones_are_read_off_the_street(t)
	_test_the_lane_a_careful_pass_walks_is_the_furthest_from_the_thing(t)
	_test_room_is_the_widest_gap_beside_a_body(t)
	_test_a_point_on_no_sidewalk_has_no_lanes(t)
	_test_her_stretch_runs_along_the_street(t)
	_test_crossing_is_an_answer_only_with_the_far_side_open_and_a_crosswalk_near(t)
	_test_a_point_stands_across_only_within_the_far_sidewalk(t)
	_test_a_far_stretch_a_loud_thing_reaches_is_no_way_across(t)
	_test_the_pass_is_summed_along_the_lane(t)

func _street() -> FakeStreetMap:
	var map := FakeStreetMap.new()
	map.lay_a_street(Vector2i(Lattices.up().period(), Lattices.across().period() + 6), 16, true)
	return map

## The middle of her two lanes on the street's left sidewalk, ten tiles down it.
func _her_line() -> Vector2:
	return Vector2(float(Lattices.up().period() + 1) * Tuning.TILE_SIZE,
			float(Lattices.across().period() + 10) * Tuning.TILE_SIZE)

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
	var on_the_road := Vector2(float(Lattices.up().period() + 3) * Tuning.TILE_SIZE, _her_line().y)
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
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 8), GameEnums.TileType.CROSSING)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var crossings := NearestCrossing.new(map)
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	t.check(street.is_a_way_across(events, crossings, 0.0, 320.0), "open across with a crosswalk near: crossing is an answer")
	events.stand_a_body(_her_line() + Vector2(160.0, 100.0), 8.0)
	t.check(street.is_a_way_across(events, crossings, 0.0, 320.0),
			"a narrow body at the far sidewalk's edge leaves her room to pass: crossing is still an answer")
	events.stand_a_body(_her_line() + Vector2(144.0, 100.0), 40.0)
	t.check(not street.is_a_way_across(events, crossings, 0.0, 320.0), "a body on the far stretch that leaves her no room: it is not")
	var shut := _street()
	shut.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 8), GameEnums.TileType.CROSSING)
	shut.close(Vector2i(Lattices.up().period() + 4, Lattices.across().period() + 12))
	var bare := _Events.new(Shipped.rows(), EventSurroundings.new())
	t.check(not FarSidewalk.new(shut, _her_line(), Vector2.DOWN).is_a_way_across(bare, NearestCrossing.new(shut), 0.0, 320.0),
			"a closed tile on the far stretch: it is not")
	var none := NearestCrossing.new(_street())
	t.check(not street.is_a_way_across(bare, none, 0.0, 320.0), "with no crosswalk within ten tiles there is nothing to cross by")
	events.free()
	bare.free()

func _test_a_point_stands_across_only_within_the_far_sidewalk(t: TestRunner) -> void:
	var street := FarSidewalk.new(_street(), _her_line(), Vector2.DOWN)
	t.check(street.stands_across(_her_line() + Vector2(144.0, 40.0)), "a point in the far sidewalk's lanes stands across")
	t.check(not street.stands_across(_her_line() + Vector2(-16.0, 40.0)), "one on her own sidewalk does not")
	t.check(not street.stands_across(_her_line() + Vector2(-100.0, 40.0)), "nor one in an alley beside her side, as near as the far curb")
	t.check(not street.stands_across(_her_line() + Vector2(64.0, 40.0)), "nor one on the carriageway")

## **A far stretch a loud thing's field reaches is no way across**: a thing in sight whose field on the lane of the stretch
## furthest from it would raise her meter over a walk past (`FarSidewalk.pass_net_beside()` above zero: louder than the
## walking decay, for a steady thing), whichever side of the street it stands on and whether it stands abreast of the
## stretch or past its end, shuts crossing; one under the decay, or out of reach, does not.
func _test_a_far_stretch_a_loud_thing_reaches_is_no_way_across(t: TestRunner) -> void:
	var map := _street()
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 8), GameEnums.TileType.CROSSING)
	var crossings := NearestCrossing.new(map)
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	var loud := Tuning.EXCITEMENT_DECAY_WALKING + 1.0
	var far_sidewalk := _her_line() + Vector2(144.0, 100.0)
	var cases: Array[Array] = [
		["a thing on the far sidewalk, loud over the stretch", far_sidewalk, loud, 60.0, false],
		["a thing on her own sidewalk whose field crosses the street", _her_line() + Vector2(-16.0, 100.0), loud, 200.0, false],
		["a thing past the stretch's end whose field reaches its last point", _her_line() + Vector2(144.0, 380.0), loud, 100.0, false],
		["a thing under the walking decay", far_sidewalk, Tuning.EXCITEMENT_DECAY_WALKING - 1.0, 60.0, true],
		["a thing whose field falls short of the stretch", _her_line() + Vector2(144.0, 700.0), loud, 100.0, true],
		["a thing on her own sidewalk whose field stays on it", _her_line() + Vector2(-16.0, 100.0), loud, 60.0, true],
	]
	for one in cases:
		var events := _Events.new(Shipped.rows(), EventSurroundings.new())
		events.stand_a_loud_thing(one[1], float(one[2]), float(one[3]))
		t.check(street.is_a_way_across(events, crossings, 0.0, 320.0) == bool(one[4]),
				"crossing %s a way across with %s" % ["is" if bool(one[4]) else "is not", one[0]])
		events.free()

## **The pass's net is summed along the lane** (`FarSidewalk.pass_net_beside()`): a thing whose field falls off with the distance
## (`1 - (d / reach)^2`, as a row's does) stands on her own sidewalk reaching 200 px, so the far lane is 160 px from it: its field
## there is 0.36 of the rate at the nearest point and 0.24 of the rate on average over the stretch of the lane inside its reach (120 px
## each way). A rate whose nearest point is over the walking decay and whose average is under it nets no rise, and one whose average
## is over nets a rise: a net read from the nearest point alone would give the first the other sign.
func _test_the_pass_is_summed_along_the_lane(t: TestRunner) -> void:
	var street := FarSidewalk.new(_street(), _her_line(), Vector2.DOWN)
	var at := _her_line() + Vector2(-16.0, 100.0)
	var lane := street.farthest_far_lane_from(at)
	var along := street.along_of(at)
	# [rate, a beat of this length (zero for a steady thing), whether the pass nets a rise, wording]
	var cases: Array[Array] = [
		[20.0, 0.0, false, "steady, 7.2 at the nearest point and 4.8 on average"],
		[30.0, 0.0, true, "steady, 10.8 at the nearest point and 7.2 on average"],
		[32.0, 5.0, false, "pulsing, 7.2 at the nearest point once its beat is averaged and 4.8 along the lane"],
		[44.0, 5.0, true, "pulsing, 9.9 at the nearest point once its beat is averaged and 6.6 along the lane"],
	]
	for one in cases:
		var thing := FakeEvent.new()
		thing.body_at = at
		thing.loudest_rate = float(one[0])
		thing.loudest_reach = 200.0
		thing.heard = 200.0
		thing.loudest_falls_off = true
		thing.pulse_length = float(one[1])
		var net := street.pass_net_beside(thing, lane, along - 200.0, along + 200.0)
		t.check((net > 0.0) == bool(one[2]), "a falling field %s nets %s (%.1f)" % [one[3], "a rise" if bool(one[2]) else "no rise", net])
		thing.free()
