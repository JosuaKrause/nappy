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
	_test_the_far_sidewalk_lies_across_the_whole_carriageway_of_the_street(t)
	_test_the_lanes_lie_where_the_streets_own_tiles_do(t)
	_test_the_way_across_is_the_screen_step_toward_the_far_sidewalk_each_way_a_street_lies(t)
	_test_a_heading_is_from_the_far_side_from_45_degrees_against_the_way_across(t)
	_test_a_point_is_on_her_side_short_of_the_far_sidewalk_and_within_the_street(t)
	_test_the_lane_abreast_of_a_point_follows_it_along_the_street(t)

func _street() -> FakeStreetMap:
	var map := FakeStreetMap.new()
	map.lay_a_street(Vector2i(Lattices.up().period(), Lattices.across().period() + 6), 16, true)
	return map

## The middle of her two lanes on the street's left sidewalk, ten tiles down it.
func _her_line() -> Vector2:
	return Lattices.px_at(Vector2(Lattices.up().period() + 1, Lattices.across().period() + 10))

## How far across the street from her line the line `tiles` tiles into the street lies, in px: `0.5` her left lane,
## `1.5` her right one, `_curb` her curb, `_middle` the middle of the carriageway, `_far_curb` the far one, `_far_lane` the
## far sidewalk's outer lane and `_frontage` its frontage, as the street's own tiles make them.
func _across(tiles: float) -> float:
	return Lattices.px_at(Vector2(Lattices.up().period() + tiles, 0.0)).x - _her_line().x

## Her curb, the middle of the carriageway, the far curb, the far sidewalk's outer lane and its frontage, in tiles into the
## street (`_across()`).
var _curb := float(Lattices.up().road_start())
var _middle := (Lattices.up().road_start() + Lattices.up().road_end()) * 0.5
var _far_curb := float(Lattices.up().road_end())
var _far_lane := Lattices.up().width() - 0.5
var _frontage := float(Lattices.up().width())

## The street's road tiles on the row `y`, laid as a crosswalk across it.
func _lay_a_crosswalk(map: FakeStreetMap, y: int) -> void:
	for offset in range(Lattices.up().road_start(), Lattices.up().road_end()):
		map.lay(Vector2i(Lattices.up().period() + offset, y), GameEnums.TileType.CROSSING)

## **How far the field of a thing on her left lane reaches when it is to cross the street**: a quarter again as far as the
## far sidewalk's outer lane lies from that lane, so that lane is four fifths of the reach from the thing (160 px of 200 on a
## street of 64 px sidewalks and road).
func _reaching_the_far_lane() -> float:
	return 1.25 * (_across(_far_lane) - _across(0.5))

func _test_her_lanes_and_the_far_ones_are_read_off_the_street(t: TestRunner) -> void:
	var map := _street()
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	t.check(street.is_on_a_sidewalk(), "the middle of two sidewalk lanes is on a sidewalk")
	t.check(street.has_a_far_side(), "and the street has a far side across its carriageway")
	var far := street.farthest_far_lane_from(_her_line() + Vector2(_across(0.5), 0.0))
	t.close_to(far.x - _her_line().x, _across(_far_lane), "the far sidewalk's furthest lane from a thing on her left lane is its outer one")

func _test_the_lane_a_careful_pass_walks_is_the_furthest_from_the_thing(t: TestRunner) -> void:
	var map := _street()
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	var thing := _her_line() + Vector2(_across(0.5), 40.0)
	t.close_to(street.farthest_lane_abreast_of(thing).x - _her_line().x, _across(1.5), "a thing in her left lane leaves the right lane to walk")
	var on_the_right := _her_line() + Vector2(_across(1.5), 40.0)
	t.close_to(street.farthest_lane_abreast_of(on_the_right).x - _her_line().x, _across(0.5), "and the other way round")

## The box of a body that reaches `by` each way from `at`.
func _reaching(at: Vector2, by: float) -> Rect2:
	return Rect2(at, Vector2.ZERO).grow(by)

func _test_room_is_the_widest_gap_beside_a_body(t: TestRunner) -> void:
	var map := _street()
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	var lane := _her_line() + Vector2(_across(0.5), 0.0)
	var leaves_24 := _across(_curb) - _across(0.5) - 24.0
	t.close_to(street.room_beside(_reaching(lane, leaves_24)), 24.0, "a body as wide either side of the middle of a lane as leaves 24 px: less than her own width")
	t.check(street.room_beside(_reaching(lane, leaves_24)) < FarSidewalk.ROOM, "so it shuts her sidewalk")
	t.check(street.room_beside(_reaching(lane, 8.0)) >= FarSidewalk.ROOM, "a narrower body leaves her room")
	t.close_to(street.room_beside(_reaching(_her_line(), 0.0)), _across(_curb), "a point in the middle leaves a lane each side")

func _test_a_point_on_no_sidewalk_has_no_lanes(t: TestRunner) -> void:
	var map := _street()
	var on_the_road := Vector2(_her_line().x + _across(_middle), _her_line().y)
	var street := FarSidewalk.new(map, on_the_road, Vector2.DOWN)
	t.check(not street.is_on_a_sidewalk(), "the middle of the carriageway is on no sidewalk")
	t.close_to(street.room_beside(_reaching(on_the_road, 0.0)), 0.0, "and leaves no room beside anything")
	t.close_to(street.farthest_lane_abreast_of(Vector2.ZERO).x, on_the_road.x, "the point itself stands in for the lane")

func _test_her_stretch_runs_along_the_street(t: TestRunner) -> void:
	var map := _street()
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	var hers := street.her_stretch(320.0)
	t.close_to(hers.size.x, _across(_curb) - _across(0.0), "her stretch is her two lanes wide")
	t.close_to(hers.size.y, 320.0, "and as long as it is asked")

func _test_crossing_is_an_answer_only_with_the_far_side_open_and_a_crosswalk_near(t: TestRunner) -> void:
	var map := _street()
	_lay_a_crosswalk(map, Lattices.across().period() + 8)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var crossings := NearestCrossing.new(map)
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	t.check(street.is_a_way_across(events, crossings, 0.0, 320.0), "open across with a crosswalk near: crossing is an answer")
	events.stand_a_body(_her_line() + Vector2(_across(_frontage), 100.0), 8.0)
	t.check(street.is_a_way_across(events, crossings, 0.0, 320.0),
			"a narrow body at the far sidewalk's edge leaves her room to pass: crossing is still an answer")
	# Standing on the far sidewalk's outer lane and leaving 8 px of it at the curb.
	events.stand_a_body(_her_line() + Vector2(_across(_far_lane), 100.0), _across(_far_lane) - _across(_far_curb) - 8.0)
	t.check(not street.is_a_way_across(events, crossings, 0.0, 320.0), "a body on the far stretch that leaves her no room: it is not")
	var shut := _street()
	_lay_a_crosswalk(shut, Lattices.across().period() + 8)
	shut.close(Vector2i(Lattices.up().period() + Lattices.up().road_end(), Lattices.across().period() + 12))
	var bare := _Events.new(Shipped.rows(), EventSurroundings.new())
	t.check(not FarSidewalk.new(shut, _her_line(), Vector2.DOWN).is_a_way_across(bare, NearestCrossing.new(shut), 0.0, 320.0),
			"a closed tile on the far stretch: it is not")
	var none := NearestCrossing.new(_street())
	t.check(not street.is_a_way_across(bare, none, 0.0, 320.0), "with no crosswalk within ten tiles there is nothing to cross by")
	events.free()
	bare.free()

func _test_a_point_stands_across_only_within_the_far_sidewalk(t: TestRunner) -> void:
	var street := FarSidewalk.new(_street(), _her_line(), Vector2.DOWN)
	t.check(street.stands_across(_her_line() + Vector2(_across(_far_lane), 40.0)), "a point in the far sidewalk's lanes stands across")
	t.check(not street.stands_across(_her_line() + Vector2(_across(0.5), 40.0)), "one on her own sidewalk does not")
	t.check(not street.stands_across(_her_line() + Vector2(-_across(_far_curb) - 4.0, 40.0)), "nor one in an alley beside her side, as near as the far curb")
	t.check(not street.stands_across(_her_line() + Vector2(_across(_middle), 40.0)), "nor one on the carriageway")

## **A far stretch a loud thing's field reaches is no way across**: a thing in sight whose field on the lane of the stretch
## furthest from it would raise her meter over a walk past (`FarSidewalk.pass_net_beside()` above zero: louder than the
## walking decay, for a steady thing), whichever side of the street it stands on and whether it stands abreast of the
## stretch or past its end, shuts crossing; one under the decay, or out of reach, does not.
func _test_a_far_stretch_a_loud_thing_reaches_is_no_way_across(t: TestRunner) -> void:
	var map := _street()
	_lay_a_crosswalk(map, Lattices.across().period() + 8)
	var crossings := NearestCrossing.new(map)
	var street := FarSidewalk.new(map, _her_line(), Vector2.DOWN)
	var loud := Tuning.EXCITEMENT_DECAY_WALKING + 1.0
	var far_sidewalk := _her_line() + Vector2(_across(_far_lane), 100.0)
	var cases: Array[Array] = [
		["a thing on the far sidewalk, loud over the stretch", far_sidewalk, loud, 60.0, false],
		["a thing on her own sidewalk whose field crosses the street", _her_line() + Vector2(_across(0.5), 100.0), loud,
				_reaching_the_far_lane(), false],
		["a thing past the stretch's end whose field reaches its last point", _her_line() + Vector2(_across(_far_lane), 380.0), loud, 100.0, false],
		["a thing under the walking decay", far_sidewalk, Tuning.EXCITEMENT_DECAY_WALKING - 1.0, 60.0, true],
		["a thing whose field falls short of the stretch", _her_line() + Vector2(_across(_far_lane), 700.0), loud, 100.0, true],
		["a thing on her own sidewalk whose field stays on it", _her_line() + Vector2(_across(0.5), 100.0), loud, 60.0, true],
	]
	for one in cases:
		var events := _Events.new(Shipped.rows(), EventSurroundings.new())
		events.stand_a_loud_thing(one[1], float(one[2]), float(one[3]))
		t.check(street.is_a_way_across(events, crossings, 0.0, 320.0) == bool(one[4]),
				"crossing %s a way across with %s" % ["is" if bool(one[4]) else "is not", one[0]])
		events.free()

## **The pass's net is summed along the lane** (`FarSidewalk.pass_net_beside()`): a thing whose field falls off with the distance
## (`1 - (d / reach)^2`, as a row's does) stands on her own sidewalk reaching a quarter again as far as the far lane lies from it
## (`_reaching_the_far_lane()`): its field there is 0.36 of the rate at the nearest point and 0.24 of the rate on average over the
## stretch of the lane inside its reach (three fifths of the reach each way). A rate whose nearest point is over the walking decay and whose average is under it nets no rise, and one whose average
## is over nets a rise: a net read from the nearest point alone would give the first the other sign.
func _test_the_pass_is_summed_along_the_lane(t: TestRunner) -> void:
	var street := FarSidewalk.new(_street(), _her_line(), Vector2.DOWN)
	var at := _her_line() + Vector2(_across(0.5), 100.0)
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
		thing.loudest_reach = _reaching_the_far_lane()
		thing.heard = _reaching_the_far_lane()
		thing.loudest_falls_off = true
		thing.pulse_length = float(one[1])
		var net := street.pass_net_beside(thing, lane, along - _reaching_the_far_lane(), along + _reaching_the_far_lane())
		t.check((net > 0.0) == bool(one[2]), "a falling field %s nets %s (%.1f)" % [one[3], "a rise" if bool(one[2]) else "no rise", net])
		thing.free()

## **The far sidewalk lies past the whole carriageway of the street she is on**, which is as wide as that street's own:
## streets running up the screen seven tiles wide (sidewalks at offsets 0 and 1 and at 5 and 6, road at 2 to 4) and across
## it six (road at 2 and 3), on blocks of eight. On the street at x = 15 to 21 her line is the middle of her two lanes on its
## left sidewalk (x = 16 tiles), and the far sidewalk's furthest lane from a thing in her left lane is the middle of tile
## 21, 176 px across; on the one at y = 14 to 19, running across, it is the middle of tile 19, 144 px across.
func _test_the_far_sidewalk_lies_across_the_whole_carriageway_of_the_street(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var down := FakeStreetMap.new(lattice)
	down.lay_a_street(Vector2i(15, 20), 16, true)
	var her := Vector2(16.0 * Tuning.TILE_SIZE, 30.0 * Tuning.TILE_SIZE)
	var street := FarSidewalk.new(down, her, Vector2.DOWN)
	t.check(street.has_a_far_side(), "a street running up the screen has a far side across its carriageway of three tiles")
	t.close_to(street.farthest_far_lane_from(her + Vector2(-16.0, 0.0)).x - her.x, 176.0,
			"and the furthest far lane from a thing in her left lane is 176 px across")
	var across := FakeStreetMap.new(lattice)
	across.lay_a_street(Vector2i(20, 14), 16, false)
	var along := Vector2(30.0 * Tuning.TILE_SIZE, 15.0 * Tuning.TILE_SIZE)
	var side := FarSidewalk.new(across, along, Vector2.RIGHT)
	t.check(side.has_a_far_side(), "a street running across has one across its carriageway of two tiles")
	t.close_to(side.farthest_far_lane_from(along + Vector2(0.0, -16.0)).y - along.y, 144.0,
			"and the furthest far lane from a thing in her upper lane is 144 px across")

## **The lanes and the edges lie where the street's own tiles do** (`Lattices.the_players_streets()`), each number worked
## out by hand: on the second street up, from 608 px, her sidewalk is 80 px in tiles of 40, the road 128 in 44 40 44 and the far
## sidewalk 80 from 816, so from her line at 648 her lanes are 20 either side, the far ones 188 and 228 across and the far
## band from 168 to 248; on the second across, from 560 px, they are 18 either side of 596, 150 and 186, and 132 to 204.
func _test_the_lanes_lie_where_the_streets_own_tiles_do(t: TestRunner) -> void:
	for row: Array in [[true, 648.0, 20.0, 188.0, 228.0, 168.0, 248.0], [false, 596.0, 18.0, 150.0, 186.0, 132.0, 204.0]]:
		var up: bool = row[0]
		var lattice := Lattices.the_players_streets()
		var map := FakeStreetMap.new(lattice)
		map.lay_a_street(Vector2i(17, 22) if up else Vector2i(24, 16), 10, up)
		var across := Vector2.RIGHT if up else Vector2.DOWN
		var her := across * float(row[1]) + across.orthogonal().abs() * 900.0
		var street := FarSidewalk.new(map, her, Vector2.DOWN if up else Vector2.RIGHT)
		var lane: float = row[2]
		t.close_to((street.farthest_lane_abreast_of(her - across) - her).dot(across), lane, "the lane on one side of her line")
		t.close_to((street.farthest_lane_abreast_of(her + across) - her).dot(across), -lane, "and on the other")
		t.close_to(street.room_beside(_reaching(her, 0.0)), lane * 2.0, "her sidewalk reaches a tile either side of it")
		t.close_to((street.farthest_far_lane_from(her) - her).dot(across), row[4], "the far sidewalk's furthest lane")
		t.close_to((street.farthest_far_lane_from(her + across * 400.0) - her).dot(across), row[3], "and its nearest")
		var near: float = row[5]
		var far: float = row[6]
		for place: Array in [[near - 1.0, false], [near + 1.0, true], [far - 1.0, true], [far + 1.0, false]]:
			t.check(street.stands_across(her + across * float(place[0])) == bool(place[1]),
					"a point %.0f px across %s on the far sidewalk" % [place[0], "is" if place[1] else "is not"])

## **The way across is the street's own fact**: the screen step from her sidewalk over the carriageway to the far
## sidewalk, one of the four directions whichever way she faces, and zero for a point on no sidewalk (no far side).
## A street running up the screen is crossed to the right from its left sidewalk and to the left from its right one; one
## running across the screen is crossed down from its upper sidewalk and up from its lower one.
func _test_the_way_across_is_the_screen_step_toward_the_far_sidewalk_each_way_a_street_lies(t: TestRunner) -> void:
	var down := _street()
	t.check(FarSidewalk.new(down, _her_line(), Vector2.DOWN).way_across() == Vector2i.RIGHT,
			"from the left sidewalk of a street up the screen it is across to the right")
	t.check(FarSidewalk.new(down, _her_line(), Vector2.UP).way_across() == Vector2i.RIGHT,
			"whichever way she walks along it")
	t.check(FarSidewalk.new(down, _her_line() + Vector2(_across(5.0), 0.0), Vector2.DOWN).way_across() == Vector2i.LEFT,
			"from its right sidewalk, to the left")
	var across := FakeStreetMap.new()
	across.lay_a_street(Vector2i(Lattices.across().period() + 4, Lattices.up().period()), 24, false)
	var upper := Lattices.px_at(Vector2(Lattices.across().period() + 12, Lattices.up().period() + 1))
	t.check(FarSidewalk.new(across, upper, Vector2.RIGHT).way_across() == Vector2i.DOWN,
			"from the upper sidewalk of a street across the screen it is down")
	t.check(FarSidewalk.new(across, Vector2(upper.x, Lattices.px_at(Vector2(0.0, Lattices.up().period() + 5)).y), Vector2.RIGHT).way_across() == Vector2i.UP,
			"from its lower sidewalk, up")
	var on_the_road := Vector2(_her_line().x + _across(_middle), _her_line().y)
	t.check(FarSidewalk.new(down, on_the_road, Vector2.DOWN).way_across() == Vector2i.ZERO,
			"a point on no sidewalk has no far side and no way across")

## **A heading is from the far side where it is turned 45 degrees or more from the street's line, away from the far
## side** (the far sidewalk lies behind the way she walks): along the street, across toward the far side and diagonally
## toward it are not; across away from it and diagonally away from it are; and a lean off the street's line is not, on
## either hand, until the heading is 45 degrees round.
func _test_a_heading_is_from_the_far_side_from_45_degrees_against_the_way_across(t: TestRunner) -> void:
	var street := FarSidewalk.new(_street(), _her_line(), Vector2.DOWN)
	t.check(not street.is_headed_from_the_far_side(Vector2.DOWN), "walking along the street is not from the far side")
	t.check(not street.is_headed_from_the_far_side(Vector2.RIGHT), "walking toward the far side is not")
	t.check(not street.is_headed_from_the_far_side(Vector2(1.0, 1.0).normalized()), "nor diagonally toward it")
	t.check(street.is_headed_from_the_far_side(Vector2.LEFT), "walking away from it is")
	t.check(street.is_headed_from_the_far_side(Vector2(-1.0, 1.0).normalized()), "and diagonally away from it")
	# A heading turned `degrees` from the street's line (which runs down the screen) toward the way away from the far side.
	for hand: float in [1.0, -1.0]:
		for lean: float in [1.0, 5.0, 20.0, 44.0]:
			var heading := Vector2(-sin(deg_to_rad(lean)), hand * cos(deg_to_rad(lean)))
			t.check(not street.is_headed_from_the_far_side(heading),
					"a heading %d degrees off the street's line, away from the far side, is not from it (hand %d)" % [lean, hand])
		var round_46 := Vector2(-sin(deg_to_rad(46.0)), hand * cos(deg_to_rad(46.0)))
		t.check(street.is_headed_from_the_far_side(round_46), "46 degrees off the street's line is (hand %d)" % hand)
	var bare := FarSidewalk.new(_street(), Vector2(_her_line().x + _across(_middle), _her_line().y), Vector2.DOWN)
	t.check(not bare.is_headed_from_the_far_side(Vector2.LEFT), "a street with no far side has no heading from it")

## **A point is on her side short of the far sidewalk and within the street**: her own sidewalk's lanes and the
## carriageway are, the far sidewalk is not, and neither is a point past her own sidewalk's outer edge (an alley, or another
## street's tiles after a turn).
func _test_a_point_is_on_her_side_short_of_the_far_sidewalk_and_within_the_street(t: TestRunner) -> void:
	var street := FarSidewalk.new(_street(), _her_line(), Vector2.DOWN)
	t.check(street.is_on_her_side(_her_line() + Vector2(_across(0.5), 40.0)), "a point on her own sidewalk is on her side")
	t.check(street.is_on_her_side(_her_line() + Vector2(_across(_middle), 40.0)), "one on the carriageway too")
	t.check(not street.is_on_her_side(_her_line() + Vector2(_across(_far_lane), 40.0)), "one on the far sidewalk is not")
	t.check(not street.is_on_her_side(_her_line() + Vector2(-_across(_far_curb) - 4.0, 40.0)), "nor one past her sidewalk's outer edge")

## **The lane abreast of a point follows the point along the street**: the lane of her sidewalk furthest from a thing, moved
## to where the thing stands now, so a thing that has walked on is read against the lane beside it and not the one it left.
func _test_the_lane_abreast_of_a_point_follows_it_along_the_street(t: TestRunner) -> void:
	var street := FarSidewalk.new(_street(), _her_line(), Vector2.DOWN)
	var thing := _her_line() + Vector2(_across(0.5), 200.0)
	var lane := street.farthest_lane_abreast_of(thing)
	t.close_to(lane.x - _her_line().x, _across(1.5), "the lane is the one furthest across from the thing")
	t.close_to(street.along_of(lane), street.along_of(thing), "and lies abreast of it along the street")
