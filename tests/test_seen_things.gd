extends RefCounted
## `SeenThings`: what she has seen ahead and the case each thing is to her way. A street is laid on a
## stand-in map, the events are a stand-in that shows the fakes set on it and which of them are wholly in
## view, and each thing is a `FakeEvent` that answers the field and the body the case is
## read from, so no city, no row and no view is built.

## Events that show the things set on them and the ones among them wholly in view.
class _Events extends EventManager:
	var shown: Array[EventInstance] = []
	var whole := {}
	var bodies: Array[EventInstance] = []

	## Overrides EventManager.rows_in_sight.
	func rows_in_sight() -> Array[EventInstance]:
		return shown

	## Overrides EventManager.sees_the_whole_of.
	func sees_the_whole_of(instance: EventInstance) -> bool:
		return whole.has(instance)

	## Overrides EventManager.bodies_centred_on.
	func bodies_centred_on(stretch: Rect2) -> Array[EventInstance]:
		var found: Array[EventInstance] = []
		for body in bodies:
			if stretch.has_point(body.body_position()):
				found.append(body)
		return found

const ROW_SIZE := 32.0


## The far sidewalk's first tile across a street running up the screen, counted from the street's first: the tile
## past its road.
static func _far() -> int:
	return Lattices.up().road_end()

func run(t: TestRunner) -> void:
	_test_nothing_is_offered_before_her_first_step(t)
	_test_each_case_is_read_off_the_field_the_body_and_the_beat(t)
	_test_first_sight_is_the_whole_box_or_half_a_second_of_it(t)
	_test_only_what_is_ahead_is_seen(t)
	_test_a_thing_carries_what_its_row_calls_it(t)
	_test_a_thing_named_by_no_case_is_never_offered(t)
	_test_a_spent_thing_is_not_offered_until_given_back(t)
	_test_the_where_asked_picks_her_sidewalk_or_elsewhere(t)
	_test_crossing_is_shut_only_by_a_body_that_leaves_no_room_across(t)
	_test_a_body_far_past_the_noise_does_not_shut_crossing(t)
	_test_not_that_way_is_not_said_of_a_thing_on_a_shut_street(t)
	_test_not_that_way_is_open_to_every_row_that_declares_a_thing_to_avoid(t)
	_test_the_street_is_asked_with_the_things_own_box(t)
	_test_not_that_way_is_said_only_if_the_box_her_route_turns_in_is_quiet(t)
	_test_not_that_way_waits_a_second_from_the_first_sort(t)
	_test_the_wait_is_counted_from_the_first_sort_whatever_its_case(t)
	_test_the_wait_is_counted_from_the_first_sort_and_not_from_first_sight(t)
	_test_not_that_way_is_said_only_of_a_thing_on_the_street_straight_on(t)
	_test_the_street_straight_on_is_as_wide_as_its_own_tiles_make_it(t)
	_test_a_thing_is_sorted_where_she_stands_only_on_a_sidewalk_of_a_street(t)
	_test_a_thing_where_the_route_changes_side_is_cross_from_its_side_and_fine_far_from_across(t)
	_test_loud_but_across_the_street_is_for_a_thing_across_the_street(t)
	_test_a_thing_on_the_street_her_way_turns_into_is_crossed_by_its_own_far_sidewalk(t)
	_test_a_thing_that_goes_away_is_still_given_back(t)
	_test_a_thing_seen_carries_its_thought_picture_and_not_its_badge(t)
	_test_a_thing_is_named_only_by_the_cases_its_row_declares(t)
	_test_a_harmless_row_is_never_told_as_noise(t)
	_test_a_row_is_told_only_by_the_answers_it_declares(t)
	_test_crossing_answers_where_the_pass_on_the_far_sidewalk_nets_no_rise(t)
	_test_crossing_reads_the_whole_pass_and_not_the_nearest_point_of_it(t)
	_test_crossing_is_no_answer_onto_a_far_sidewalk_another_things_noise_is_on(t)
	_test_a_thing_on_the_sidewalk_the_line_leads_along_is_ahead_before_she_turns_to_it(t)
	_test_how_far_off_the_line_is_still_her_sidewalk_is_that_streets_own(t)
	_test_a_thing_to_cross_for_is_still_to_cross_for_until_one_of_the_three_facts_turns_false(t)
	_test_a_thing_that_walks_on_along_her_sidewalk_is_still_to_cross_for(t)
	_test_a_thing_that_is_gone_or_has_left_the_street_is_no_longer_to_cross_for(t)
	_test_a_thing_that_has_gone_over_or_left_the_street_is_no_longer_to_cross_for_by_its_place_alone(t)

func _street() -> FakeStreetMap:
	var map := FakeStreetMap.new()
	map.lay_a_street(Vector2i(Lattices.up().period(), Lattices.across().period() + 4), 24, true)
	return map

## The middle of her two lanes, `tiles` down the street from its first row.
func _her(tiles: int) -> Vector2:
	return Lattices.px_at(Vector2(Lattices.up().period() + 1, Lattices.across().period() + 4 + tiles))

## The middle of her left lane, `tiles` down the street, level with `_her()`.
func _on_her_lane(tiles: int) -> Vector2:
	return Vector2(_x(Lattices.up().period() + 0.5), _her(tiles).y)

## Where the line `tile` tiles across the map lies, in px (`Lattices.px_at()`).
static func _x(tile: float) -> float:
	return Lattices.px_at(Vector2(tile, 0.0)).x

## **How far the field of a thing on her left lane reaches when it is to cross the street**: a quarter again as far as the
## far sidewalk's outer lane lies from that lane, so that lane is four fifths of the reach from the thing (160 px of 200 on a
## street of 64 px sidewalks and road). A field that falls off (`1 - (d / reach)^2`) is then 0.36 of its rate where the far
## lane comes nearest and 0.24 on average over the stretch of the lane inside its reach, on every street.
static func _reaching_the_far_lane() -> float:
	return 1.25 * (_x(Lattices.up().period() + _far() + 1.5) - _x(Lattices.up().period() + 0.5))

func _frame(at: Vector2, delta := 0.1, walking := true, heading := Vector2.DOWN) -> HintFrame:
	return HintFrame.new(at, heading, delta, walking)

## A thing at `at` that is loud at `rate` within `reach` of itself.
func _thing(at: Vector2, rate: float, reach: float, row := "events/thing") -> FakeEvent:
	var thing := FakeEvent.new()
	thing.position = at
	thing.body_at = at
	thing.box = Rect2(Vector2(-ROW_SIZE, -ROW_SIZE) / 2.0, Vector2(ROW_SIZE, ROW_SIZE))
	thing.field_peak = 5.0 if rate > 0.0 else 0.0
	thing.loudest_rate = rate
	thing.loudest_reach = reach
	thing.heard = reach
	thing.row_name = row
	return thing

func _everywhere(thing: FakeEvent, events: _Events) -> void:
	events.shown.append(thing)
	events.whole[thing] = true

## Looks enough to have waited out a *not that way*'s wait, whatever its length: for the tests that only need it offered.
func _waited_looks() -> int:
	return roundi(SeenThings.NOT_THAT_WAY_AFTER_SECONDS / SeenThings.LOOK_EVERY_SECONDS)

## The looks, at a tenth of a second each, in the second a thought must stand to be read (`HintWatch.STAND_SECONDS`), the
## floor the wait exists for: counted from that and never from the wait, so a wait set shorter fails the tests that use it.
func _reading_looks() -> int:
	return roundi(HintWatch.STAND_SECONDS / SeenThings.LOOK_EVERY_SECONDS)

## The looks it takes a *not that way* to be offered: the first look sorts the thing, and the wait is counted from it.
func _looks_to_offer() -> int:
	return ceili(SeenThings.NOT_THAT_WAY_AFTER_SECONDS / SeenThings.LOOK_EVERY_SECONDS) + 1

## Looks `looks` times at her walking at `her`, a tenth of a second apart: the first look is the one that first sorts what
## is in view, and `looks` is how many have passed.
func _look_for(things: SeenThings, her: Vector2, looks: int) -> void:
	for i in looks:
		things.look(_frame(her if i == 0 else her + Vector2(0.0, 4.0)))

## A `SeenThings` that has seen her take her first step at `her` and look.
func _walking(map: FakeStreetMap, events: _Events, her: Vector2) -> SeenThings:
	var things := SeenThings.new(events, map, NearestCrossing.new(map), FakeOpenStreet.new())
	things.begin_walk(null)
	things.look(_frame(her))
	things.look(_frame(her + Vector2(0.0, 4.0)))
	return things

## A route that runs down her street and turns off it, the way `test_her_way` lays one.
func _route_that_turns_off() -> FakeLineRoute:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var route := FakeLineRoute.new()
	route.lay(Rect2i(p.x, p.y + 4, 2, 6), 0, Vector2i.DOWN, true)
	route.lay(Rect2i(p.x - 2, p.y + 10, 6, 6), 6, Vector2i.RIGHT, false)
	route.lay(Rect2i(p.x + 4, p.y + 12, 10, 2), 7, Vector2i.RIGHT, true)
	return route

func _all() -> Array[SeenCase.Kind]:
	return [SeenCase.Kind.CROSS, SeenCase.Kind.KEEP_AWAY, SeenCase.Kind.NOT_THAT_WAY,
			SeenCase.Kind.FINE_FAR, SeenCase.Kind.FINE_ROOM, SeenCase.Kind.FINE_QUIET]

func _case_of(thing: FakeEvent, map: FakeStreetMap) -> SeenCase.Kind:
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	_everywhere(thing, events)
	var found := _walking(map, events, _her(2)).nearest(_all())
	events.free()
	thing.free()
	return found.case() if found != null else SeenCase.Kind.NONE

## **A thing carries the key its row says she calls it**, taken when it is sorted, so her words name the thing the
## row declares and no other.
func _test_a_thing_carries_what_its_row_calls_it(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7), 10.0, 1000.0)
	thing.thought_spec = ThoughtSpec.to_avoid().called(&"leaf_blower")
	_everywhere(thing, events)
	var found := _walking(map, events, _her(2)).nearest(_all())
	t.check(found != null and found.called() == &"leaf_blower", "the thing is called what its row says")
	events.free()
	thing.free()

func _test_nothing_is_offered_before_her_first_step(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7), 10.0, 1000.0)
	_everywhere(thing, events)
	var things := SeenThings.new(events, map, NearestCrossing.new(map), FakeOpenStreet.new())
	things.begin_walk(null)
	things.look(_frame(_her(2), 0.1, false))
	things.look(_frame(_her(2), 0.1, false))
	t.check(things.nearest(_all()) == null, "standing where the walk began, nothing is offered, whatever is in view")
	things.look(_frame(_her(2) + Vector2(0.0, 8.0), 0.1, false))
	t.check(things.nearest(_all()) == null,
			"a push that moves her is not her first step: nothing is offered while she does not walk herself")
	things.look(_frame(_her(2) + Vector2(0.0, 8.0), 0.1, true))
	t.check(things.nearest(_all()) != null, "after her own first step, the thing already in view is first seen")
	events.free()
	thing.free()

func _test_each_case_is_read_off_the_field_the_body_and_the_beat(t: TestRunner) -> void:
	var map := _street()
	var on_her_lane := _on_her_lane(7)
	var quiet := _thing(on_her_lane, 0.0, 0.0)
	quiet.thought_spec = ThoughtSpec.harmless_quiet()
	t.check(_case_of(quiet, map) == SeenCase.Kind.FINE_QUIET, "a quiet thing on her sidewalk is fine, quiet")
	var roomy := _thing(on_her_lane, 3.0, 1000.0)
	roomy.thought_spec = ThoughtSpec.harmless_with_room()
	t.check(_case_of(roomy, map) == SeenCase.Kind.FINE_ROOM,
			"a loud one whose field is under the walking decay at her furthest lane is fine, with room")
	t.check(_case_of(_thing(on_her_lane, 10.0, 1000.0), map) == SeenCase.Kind.KEEP_AWAY,
			"one that reaches her way with no crosswalk near is keep away")
	var far := _thing(Vector2(_x(Lattices.up().period() + _far() + 0.5), _her(7).y), 3.0, 1000.0)
	t.check(_case_of(far, map) == SeenCase.Kind.FINE_FAR, "a loud one on the far sidewalk, short of her way, is fine, far")
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var across := _thing(on_her_lane, 10.0, 100.0)
	t.check(_case_of(across, map) == SeenCase.Kind.CROSS,
			"one whose field stops short of the far sidewalk, with a crosswalk near and the far side open, is cross")

## **A thing is ahead of her within 72 degrees of her facing, or, on a walk with a route line, on the sidewalk the line leads
## along and more than a tile on**: a thing round the corner the line turns at is seen before she has turned to face it
## (the dog walker coming down the street the line turns onto); the same thing on the far sidewalk of that street is not,
## and with no route a thing round a corner is ahead of her by her facing alone.
func _test_a_thing_on_the_sidewalk_the_line_leads_along_is_ahead_before_she_turns_to_it(t: TestRunner) -> void:
	var map := _street()
	var p := Vector2(Lattices.game().box_origin(Vector2i.ONE))
	var her := Lattices.px_at(p + Vector2(1.0, 12.0))
	var round_the_corner := Lattices.px_at(p + Vector2(7.0, 13.0))
	var across_that_street := Lattices.px_at(p + Vector2(7.0, 8.0))
	t.check(_is_offered(_thing(round_the_corner, 10.0, 1000.0), _route_that_turns_off(), map, her),
			"a thing on the line's sidewalk round the corner is sorted before she has turned to it")
	t.check(not _is_offered(_thing(across_that_street, 10.0, 1000.0), _route_that_turns_off(), map, her),
			"the same thing across that street, off the line's sidewalk, is not ahead of her")
	t.check(not _is_offered(_thing(round_the_corner, 10.0, 1000.0), null, map, her),
			"on a walk with no route a thing round a corner is ahead only by her facing")

## **How far off the line a thing still stands on her sidewalk is the street's own, the one the line leads along**: half
## its sidewalk and half the distance of its two lanes, 60 px on a street up the screen of the widths the player chose and
## 54 on one across. She comes to the corner the line turns at, facing past it, and the thing is 300 px down the street
## the line leads onto, over the curb from its sidewalk: within that of the line it is ahead of her, past it not.
func _test_how_far_off_the_line_is_still_her_sidewalk_is_that_streets_own(t: TestRunner) -> void:
	var map := FakeStreetMap.new(Lattices.the_players_streets())
	map.lay_a_street(Vector2i(0, 16), 50, false)
	map.lay_a_street(Vector2i(17, 0), 50, true)
	for turn: Array in [[true, 58.0, true], [true, 62.0, false], [false, 52.0, true], [false, 56.0, false]]:
		var onto_one_up: bool = turn[0]
		var off: float = turn[1]
		var route := FakeLineRoute.new()
		# The corner is the middle of the far sidewalk of the street up (856) and of the near one of the street across (596).
		var corner := Vector2(856.0, 596.0)
		var at := corner + Vector2(-off, 300.0)
		if onto_one_up:
			route.lay(Rect2i(10, 16, 7, 2), 0, Vector2i.RIGHT, true)
			route.lay(Rect2i(17, 16, 7, 6), 7, Vector2i.DOWN, false)
			route.lay(Rect2i(22, 22, 2, 14), 8, Vector2i.DOWN, true)
		else:
			route.lay(Rect2i(22, 6, 2, 10), 0, Vector2i.DOWN, true)
			route.lay(Rect2i(17, 16, 7, 6), 10, Vector2i.RIGHT, false)
			route.lay(Rect2i(24, 16, 14, 2), 11, Vector2i.RIGHT, true)
			at = corner + Vector2(300.0, off)
		var heading := Vector2.RIGHT if onto_one_up else Vector2.DOWN
		t.check(_is_offered(_thing(at, 10.0, 1000.0), route, map, corner - heading * 10.0, heading) == bool(turn[2]),
				"%.0f px off the line down a street running %s, a thing is %s of her" % [off,
				"up" if onto_one_up else "across", "ahead" if turn[2] else "not ahead"])

## Whether `thing` is offered to her at `her` going `heading`, walking `route` (null for none) on `map`.
func _is_offered(thing: FakeEvent, route: TutorialRoute, map: FakeStreetMap, her: Vector2, heading := Vector2.DOWN) -> bool:
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	_everywhere(thing, events)
	var things := SeenThings.new(events, map, NearestCrossing.new(map), FakeOpenStreet.new())
	things.begin_walk(route)
	things.look(_frame(her, 0.1, true, heading))
	things.look(_frame(her + heading * 4.0, 0.1, true, heading))
	var offered := things.nearest(_all()) != null
	events.free()
	thing.free()
	return offered

func _test_first_sight_is_the_whole_box_or_half_a_second_of_it(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7), 10.0, 1000.0)
	events.shown.append(thing)
	var her := _her(2)
	var things := _walking(map, events, her)
	t.check(things.nearest(_all()) == null, "a thing only partly in view is not yet seen")
	things.look(_frame(her + Vector2(0.0, 5.0)))
	t.check(things.nearest(_all()) == null, "nor after four tenths of a second")
	for i in range(2):
		things.look(_frame(her + Vector2(0.0, 8.0 + i)))
	t.check(things.nearest(_all()) != null, "but after half a second of it in view, it is")
	events.whole[thing] = true
	var again := _walking(map, events, her)
	t.check(again.nearest(_all()) != null, "and the whole box in view is seen at once")
	events.free()
	thing.free()

func _test_only_what_is_ahead_is_seen(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var behind := _thing(_on_her_lane(0), 10.0, 1000.0)
	_everywhere(behind, events)
	t.check(_walking(map, events, _her(5)).nearest(_all()) == null, "a thing behind her is not seen")
	events.free()
	behind.free()

func _test_a_thing_named_by_no_case_is_never_offered(t: TestRunner) -> void:
	var map := _street()
	var at := _on_her_lane(7)
	var chaser := _thing(at, 10.0, 1000.0)
	chaser.pursuing = true
	chaser.thought_spec = ThoughtSpec.none()
	t.check(_case_of(chaser, map) == SeenCase.Kind.NONE, "a thing that chases her is named by no case")
	var car := _thing(at, 10.0, 1000.0)
	car.is_a_car = true
	car.thought_spec = ThoughtSpec.none()
	t.check(_case_of(car, map) == SeenCase.Kind.NONE, "nor a driving car")
	var lethal := _thing(at, 10.0, 1000.0)
	lethal.lethal = true
	lethal.thought_spec = ThoughtSpec.none()
	t.check(_case_of(lethal, map) == SeenCase.Kind.NONE, "nor one that ends the day")
	var wall := _thing(at, 3.0, 1000.0)
	wall.solid = true
	wall.solid_extent = 40.0
	t.check(_case_of(wall, map) == SeenCase.Kind.NONE,
			"nor a solid body that leaves her less than her own width: the cross-the-street thought's")
	var off := _thing(Vector2(-4000.0, 4000.0), 3.0, 1000.0)
	t.check(_case_of(off, map) == SeenCase.Kind.NONE, "nor one on no street she walks")

func _test_a_spent_thing_is_not_offered_until_given_back(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7), 10.0, 1000.0)
	_everywhere(thing, events)
	var things := _walking(map, events, _her(2))
	var found := things.nearest(_all())
	t.check(found != null and found.event() == thing, "the thing is offered")
	things.spend(found)
	t.check(things.nearest(_all()) == null, "once spent it is offered no more")
	things.give_back(found)
	t.check(things.nearest(_all()) != null, "and again once its thought is given back")
	events.free()
	thing.free()

func _test_the_where_asked_picks_her_sidewalk_or_elsewhere(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	# Seven tiles down her sidewalk, and three down the far one: nearer her across the street, however wide its carriageway.
	var near := _thing(_on_her_lane(9), 0.0, 0.0)
	near.thought_spec = ThoughtSpec.harmless_quiet()
	var far := _thing(Vector2(_x(Lattices.up().period() + _far() + 0.5), _her(5).y), 3.0, 1000.0)
	_everywhere(near, events)
	_everywhere(far, events)
	var things := _walking(map, events, _her(2))
	var hers := things.nearest(_all(), SeenThings.Where.HER_SIDEWALK)
	var elsewhere := things.nearest(_all(), SeenThings.Where.ELSEWHERE)
	t.check(hers != null and hers.event() == near, "on her sidewalk is the one on it")
	t.check(elsewhere != null and elsewhere.event() == far, "elsewhere is the one across the street")
	t.check(things.nearest(_all()).event() == far, "and anywhere is the nearest of the two")
	events.free()
	near.free()
	far.free()

## **Crossing is shut only by a body that leaves her no room on the far sidewalk**, not by any solid body
## along it: a narrow one leaves her room (and so the thing is cross), a wide one does not (keep away).
func _test_crossing_is_shut_only_by_a_body_that_leaves_no_room_across(t: TestRunner) -> void:
	var map := _street()
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var on_her_lane := _on_her_lane(7)
	var far_edge := Vector2(_x(Lattices.up().period() + _far() + 2) - 8.0, _her(7).y)
	var cases: Array[Array] = [[8.0, SeenCase.Kind.CROSS], [40.0, SeenCase.Kind.KEEP_AWAY]]
	for width in cases:
		var events := _Events.new(Shipped.rows(), EventSurroundings.new())
		var dog := _thing(on_her_lane, 10.0, 100.0)
		var body := _thing(far_edge if width[0] == 8.0 else Vector2(_x(Lattices.up().period() + _far() + 1), _her(7).y), 0.0, 0.0)
		body.solid = true
		body.solid_extent = width[0]
		events.bodies.append(body)
		_everywhere(dog, events)
		var found := _walking(map, events, _her(2)).nearest(_all())
		t.check(found != null and found.case() == width[1],
				"a body %d px each side of its middle across the street makes the dog walker %s" % [
				int(width[0]), SeenCase.id_of(width[1])])
		events.free()
		dog.free()
		body.free()

## **The far sidewalk is open abreast of the noise**, from where it is first heard to where it is left
## behind: a wide body on the far sidewalk before or past that is no reason to keep away.
func _test_a_body_far_past_the_noise_does_not_shut_crossing(t: TestRunner) -> void:
	var map := _street()
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var dog := _thing(_on_her_lane(7), 10.0, 100.0)
	var stall := _thing(Vector2(_x(Lattices.up().period() + _far() + 1), _her(17).y), 0.0, 0.0)
	stall.solid = true
	stall.solid_extent = 40.0
	events.bodies.append(stall)
	var before := _thing(Vector2(_x(Lattices.up().period() + _far() + 1), _her(2).y), 0.0, 0.0)
	before.solid = true
	before.solid_extent = 40.0
	events.bodies.append(before)
	_everywhere(dog, events)
	var found := _walking(map, events, _her(2)).nearest(_all())
	t.check(found != null and found.case() == SeenCase.Kind.CROSS,
			"a wide body on the far sidewalk before the noise is heard and one ten tiles past it leave crossing the answer")
	events.free()
	dog.free()
	stall.free()
	before.free()

## A route that runs down her street and turns off it at the fourth row, so that what stands on the street beyond the corner is
## straight on from her and off the line.
func _route_that_turns_off_early() -> FakeLineRoute:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var route := FakeLineRoute.new()
	route.lay(Rect2i(p.x, p.y + 4, 2, 3), 0, Vector2i.DOWN, true)
	route.lay(Rect2i(p.x, p.y + 7, 12, 2), 3, Vector2i.RIGHT, true)
	return route

## What the route that turns off her street is walked with: the loud thing `thing_row` rows down it, `street` the asker of
## whether the street straight on is open (a fake that answers what it is told).
func _not_that_way_case(thing_row: int, street: FakeOpenStreet, declared: ThoughtSpec = null) -> SeenCase.Kind:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(thing_row - p.y - 4), 10.0, 40.0)
	if declared != null:
		thing.thought_spec = declared
	_everywhere(thing, events)
	var things := SeenThings.new(events, map, NearestCrossing.new(map), street)
	things.begin_walk(_route_that_turns_off_early())
	_look_for(things, _her(2), _waited_looks() + 2)
	var found := things.nearest(_all())
	events.free()
	thing.free()
	return found.case() if found != null else SeenCase.Kind.NONE

## **Not that way is said only where that way is open to her**: a loud thing on the street straight on is *not that way*
## where the street is open to it, and named by no case where it is shut, since the barrier and not the noise is why she
## cannot go there. What shuts a street is `OpenStreet`'s own suite's business; this one is handed the answer.
func _test_not_that_way_is_not_said_of_a_thing_on_a_shut_street(t: TestRunner) -> void:
	var thing_row := Lattices.across().period() + 12
	t.check(_not_that_way_case(thing_row, FakeOpenStreet.new(true)) == SeenCase.Kind.NOT_THAT_WAY,
			"a loud thing on an open street straight on is not that way")
	t.check(_not_that_way_case(thing_row, FakeOpenStreet.new(false)) == SeenCase.Kind.NONE,
			"the same thing where that street is shut is named by no case")

## **Day 2's crash in the route's mouth stays *not that way***: the row declares a thing to avoid and nothing more
## (never crossed for), and *not that way* is open to every such row, where the street straight on is open
## to her or the thing is what shuts it. A row declared harmless, or none, never gets it, however loud its field.
func _test_not_that_way_is_open_to_every_row_that_declares_a_thing_to_avoid(t: TestRunner) -> void:
	var thing_row := Lattices.across().period() + 12
	var open := FakeOpenStreet.new(true)
	t.check(_not_that_way_case(thing_row, open, Shipped.rows().by_id("car_accident").thought()) == SeenCase.Kind.NOT_THAT_WAY,
			"the crash seal, declared a thing to avoid and nothing more, is not that way")
	t.check(_not_that_way_case(thing_row, open, ThoughtSpec.to_avoid()) == SeenCase.Kind.NOT_THAT_WAY,
			"a row declared a thing to avoid with no answer is not that way")
	t.check(_not_that_way_case(thing_row, open, ThoughtSpec.harmless_with_room()) == SeenCase.Kind.NONE,
			"a harmless row is not that way for no field")
	t.check(_not_that_way_case(thing_row, open, ThoughtSpec.none()) == SeenCase.Kind.NONE,
			"and a row declared none is named by no case")

## A route that runs down her street and turns off it inside the next junction box down (`_next_box()`, the box the
## corner's tile stands in), so that what stands on the street past the box is straight on from her.
func _route_that_turns_off_in_a_box() -> FakeLineRoute:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var box := _next_box()
	var route := FakeLineRoute.new()
	route.lay(Rect2i(p.x, p.y + 4, 2, box - 3), 0, Vector2i.DOWN, true)
	route.lay(Rect2i(p.x, p.y + box + 1, 12, 2), box - 3, Vector2i.RIGHT, true)
	return route

## How many rows below the first box's first row (`Lattices.game().box_origin(Vector2i.ONE)`) the next junction box down
## her street begins: a period of the streets across.
static func _next_box() -> int:
	return Lattices.across().period()

## What the route that turns off in a box is walked with: the loud thing on the street straight on past the box, on the
## third row of the block past it, and `reach` pixels loud at its beat's top, and her up the street from it by as far as
## her way looks ahead (`HerWay.LOOK_PX`).
func _case_past_the_box(reach: float) -> SeenCase.Kind:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var at := _on_her_lane(_next_box() + 4)
	var thing := _thing(at, 10.0, reach)
	_everywhere(thing, events)
	var things := SeenThings.new(events, map, NearestCrossing.new(map), FakeOpenStreet.new())
	things.begin_walk(_route_that_turns_off_in_a_box())
	_look_for(things, Vector2(_her(0).x, at.y - HerWay.LOOK_PX), _waited_looks() + 2)
	var found := things.nearest(_all())
	events.free()
	thing.free()
	return found.case() if found != null else SeenCase.Kind.NONE

## **Not that way is said only if the thing is quiet everywhere on the box where her route turns off**: a thing whose field
## reaches that box (the corner she rounds on her own route is where it lands on her) gets no thought, and the same thing
## beyond reach of the box, far down the street straight on and quiet on the box as the crash on day 2 is, keeps it. **The box is
## read whole, never the route's line**: the 80 px thing is 64 px from the box's far edge and about 190 px from the route's
## line, which crosses the box where its noise does not reach, so the check that refuses it is also the one that fails when
## the box test reads the line in place of the box.
func _test_not_that_way_is_said_only_if_the_box_her_route_turns_in_is_quiet(t: TestRunner) -> void:
	t.check(_case_past_the_box(40.0) == SeenCase.Kind.NOT_THAT_WAY,
			"a thing quiet on the box her route turns in, far past it, is still not that way")
	t.check(_case_past_the_box(80.0) == SeenCase.Kind.NONE,
			"the same thing, its field reaching the box her route turns in, is named by no case")

## **The street is asked about the thing's own place and its own drawn box**, so a thing that is itself what shuts the street
## (day 2's loud crash in the route's mouth) is left out of the tiles asked and keeps its thought.
func _test_the_street_is_asked_with_the_things_own_box(t: TestRunner) -> void:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(8), 10.0, 40.0)
	_everywhere(thing, events)
	var street := FakeOpenStreet.new()
	var things := SeenThings.new(events, map, NearestCrossing.new(map), street)
	things.begin_walk(_route_that_turns_off_early())
	_look_for(things, _her(2), _waited_looks() + 2)
	t.check(street.asks > 0, "the street is asked of a thing that could be not that way")
	t.check(street.last_at == thing.body_at, "about the place the thing stands")
	t.check(street.last_own == Rect2(thing.global_position + thing.box.position, thing.box.size),
			"and with the box its drawing fills, in the world")
	events.free()
	thing.free()

## **Sorted where she stands**: a route whose line changes side and goes on along her street, and a loud thing on the
## sidewalk it leaves, which she walks. From that sidewalk it is *cross* (the far sidewalk is open and a crosswalk is near),
## and from across the street *fine, far*; never *not that way*.
func _test_a_thing_where_the_route_changes_side_is_cross_from_its_side_and_fine_far_from_across(t: TestRunner) -> void:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street()
	map.lay(Vector2i(p.x + 2, p.y + 4 + 10), GameEnums.TileType.CROSSING)
	var route := FakeLineRoute.new()
	route.lay(Rect2i(p.x, p.y + 4, 2, 6), 0, Vector2i.DOWN, true)
	route.lay(Rect2i(p.x + 4, p.y + 4 + 12, 2, 8), 6, Vector2i.DOWN, true)
	var places: Array[Vector2] = [_her(2), Vector2(_x(Lattices.up().period() + _far() + 1), _her(2).y)]
	var expected: Array[SeenCase.Kind] = [SeenCase.Kind.CROSS, SeenCase.Kind.FINE_FAR]
	var wording: Array[String] = ["on its own sidewalk, where the line leaves it, the thing is cross",
			"across the street, where the line goes on, it is fine, far"]
	for k in places.size():
		var events := _Events.new(Shipped.rows(), EventSurroundings.new())
		var thing := _thing(_on_her_lane(9), 10.0, 100.0)
		_everywhere(thing, events)
		var things := SeenThings.new(events, map, NearestCrossing.new(map), FakeOpenStreet.new())
		things.begin_walk(route)
		things.look(_frame(places[k], 0.1, true))
		things.look(_frame(places[k] + Vector2(0.0, 4.0), 0.1, true))
		var found := things.nearest(_all())
		t.check(found != null and found.case() == expected[k], wording[k])
		events.free()
		thing.free()

## **Loud, but across the street is for a thing across the street**: one on her own side off the sidewalk (an
## alley mouth) is no such thing, and is named by no case.
func _test_loud_but_across_the_street_is_for_a_thing_across_the_street(t: TestRunner) -> void:
	var map := _street()
	var alley := _thing(Vector2(_x(Lattices.up().period() - 0.5), _her(7).y), 3.0, 1000.0)
	t.check(_case_of(alley, map) == SeenCase.Kind.NONE, "a loud thing in an alley beside her side is named by no case")
	var across := _thing(Vector2(_x(Lattices.up().period() + _far() + 0.5), _her(7).y), 3.0, 1000.0)
	t.check(_case_of(across, map) == SeenCase.Kind.FINE_FAR, "one on the far sidewalk is fine, far")

## **A thing seen carries the picture of a thought about it**, not its badge's: a dog walker's badge draws the
## walker, and the cloud draws the dog.
func _test_a_thing_seen_carries_its_thought_picture_and_not_its_badge(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7), 10.0, 1000.0)
	thing.badge_names = [&"events/person"]
	thing.thought_drawn = ThoughtPicture.overlaid([&"events/dog"] as Array[StringName], Vector2(26.0, 20.0))
	_everywhere(thing, events)
	var found := _walking(map, events, _her(2)).nearest(_all())
	t.check(found != null and found.picture() == thing.thought_picture(), "a thing seen carries its thought picture")
	t.check(found != null and found.picture().names() != thing.silhouette(), "and not its badge's")
	events.free()
	thing.free()

## **A thing is named only by the cases its row declares** (`ThoughtSpec`): on her sidewalk quiet, with a weak
## field, and across the street, each is a case for a thing whose row declares that harmless thought (or the
## answer, across the street) and none for a thing whose row declares none or another kind (the fixture is
## proven live first).
func _test_a_thing_is_named_only_by_the_cases_its_row_declares(t: TestRunner) -> void:
	var map := _street()
	var on_her_lane := _on_her_lane(7)
	var across_at := Vector2(_x(Lattices.up().period() + _far() + 0.5), _her(7).y)
	var cases := {"quiet": [on_her_lane, 0.0, 0.0, SeenCase.Kind.FINE_QUIET, ThoughtSpec.harmless_quiet()],
			"with room": [on_her_lane, 3.0, 1000.0, SeenCase.Kind.FINE_ROOM, ThoughtSpec.harmless_with_room()],
			"far": [across_at, 3.0, 1000.0, SeenCase.Kind.FINE_FAR, ThoughtSpec.to_avoid().fine_across()]}
	for name: String in cases.keys():
		var c: Array = cases[name]
		var at: Vector2 = c[0]
		var declared: ThoughtSpec = c[4]
		var live := _thing(at, float(c[1]), float(c[2]))
		live.thought_spec = declared
		t.check(_case_of(live, map) == c[3], "fine, %s is a case for a thing whose row declares it" % name)
		var mute := _thing(at, float(c[1]), float(c[2]))
		mute.thought_spec = ThoughtSpec.none()
		t.check(_case_of(mute, map) == SeenCase.Kind.NONE, "and none for one whose row declares none (%s)" % name)
		var other := _thing(at, float(c[1]), float(c[2]))
		other.thought_spec = ThoughtSpec.to_avoid() if declared != null and not declared.is_to_avoid() \
				else ThoughtSpec.harmless_quiet()
		t.check(_case_of(other, map) == SeenCase.Kind.NONE, "or for one whose row declares the other kind (%s)" % name)

## **A harmless row is named by no case where its field reaches her way**: a thing that costs her is a thing to
## avoid, or none.
func _test_a_harmless_row_is_never_told_as_noise(t: TestRunner) -> void:
	var map := _street()
	var on_her_lane := _on_her_lane(7)
	var cart := _thing(on_her_lane, 10.0, 1000.0)
	cart.thought_spec = ThoughtSpec.harmless_with_room()
	t.check(_case_of(cart, map) == SeenCase.Kind.NONE, "a harmless row whose field reaches her way is named by no case")

## **The answers a row declares are the only ones it is told by**, one test a fallback, each through the real row:
## a thing that comes at her faster than she walks is *keep away* and never *cross*, the night raid, the man shouting where the far sidewalk is in his noise, the loudspeaker mast and the
## steam are *keep away*, a burning building and a food cart across the street are named by no case.
func _test_a_row_is_told_only_by_the_answers_it_declares(t: TestRunner) -> void:
	var map := _street()
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var on_her_lane := _on_her_lane(7)
	var across_at := Vector2(_x(Lattices.up().period() + _far() + 0.5), _her(7).y)
	var near_crossing := _thing(on_her_lane, 10.0, 100.0)
	near_crossing.thought_spec = Shipped.rows().by_id("dog_walker").thought()
	t.check(_case_of(near_crossing, map) == SeenCase.Kind.CROSS,
			"fixture: the dog walker's row, loud on her sidewalk with a crosswalk near and the far side quiet, is cross")
	for id: String in ["loose_dog", "schoolchildren", "street_chase"]:
		var comes_at_her := _thing(on_her_lane, 10.0, 100.0)
		comes_at_her.thought_spec = Shipped.rows().by_id(id).thought()
		t.check(_case_of(comes_at_her, map) == SeenCase.Kind.KEEP_AWAY,
				"'%s' is keep away where the dog walker is cross, and never cross" % id)
	var yeller := _thing(on_her_lane, 10.0, 100.0)
	yeller.thought_spec = Shipped.rows().by_id("homeless_yeller").thought()
	t.check(_case_of(yeller, map) == SeenCase.Kind.CROSS,
			"fixture: the man shouting, whose row is crossed for, is cross where the far sidewalk is free of his noise")
	for id: String in ["homeless_yeller", "basement_steam", "night_raid", "protest", "busker", "ice_cream_van", "dog_walker",
			"cafe_tables"]:
		var reaching := _thing(on_her_lane, 10.0, 1000.0)
		reaching.thought_spec = Shipped.rows().by_id(id).thought()
		t.check(_case_of(reaching, map) == SeenCase.Kind.KEEP_AWAY,
				"'%s' whose noise reaches the far sidewalk too is keep away, a case of its own for none" % id)
	var fire := _thing(on_her_lane, 0.0, 0.0)
	fire.thought_spec = Shipped.rows().by_id("burning_building").thought()
	t.check(_case_of(fire, map) == SeenCase.Kind.NONE, "a burning building on her sidewalk is named by no case")
	var cart := _thing(across_at, 3.0, 1000.0)
	cart.thought_spec = Shipped.rows().by_id("food_cart").thought()
	t.check(_case_of(cart, map) == SeenCase.Kind.NONE, "a food cart across the street is named by no case")
	var pigeons := _thing(across_at, 3.0, 1000.0)
	pigeons.thought_spec = Shipped.rows().by_id("pigeon_flock").thought()
	t.check(_case_of(pigeons, map) == SeenCase.Kind.FINE_FAR, "fixture: the pigeons across the street are fine, far")
	var dog := _thing(across_at, 3.0, 1000.0)
	dog.thought_spec = Shipped.rows().by_id("loose_dog").thought()
	t.check(_case_of(dog, map) == SeenCase.Kind.NONE, "and the loose dog, which declares no fine-from-across, is not")

## **Crossing is an answer where a walk past on the far sidewalk raises her meter no higher than it began**
## (`FarSidewalk.pass_net_beside()`: the field averaged over a whole beat against the walking decay, summed over the
## lane inside its reach), not where the top of its beat is under the decay: a pulsing thing whose top is above the decay
## on the far lane but whose mean is under it is still *cross* (she calms on the way past; inbox #2080 in dappled-otter),
## and one whose mean is over is *keep away*. The test is shared by every row that declares crossing, so each is asked;
## a row that does not declare it is *keep away* whatever it hears. The rates sit either side of the line a pulse of
## 0.625 makes of the decay (6 / 0.625 = 9.6).
func _test_crossing_answers_where_the_pass_on_the_far_sidewalk_nets_no_rise(t: TestRunner) -> void:
	var map := _street()
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var on_her_lane := _on_her_lane(7)
	var crossed_for: Array[String] = ["homeless_yeller", "dog_walker", "busker", "market_stall", "leaf_blower", "ice_cream_van",
			"cafe_tables"]
	var every: Array[String] = crossed_for.duplicate()
	every.append_array(["basement_steam", "night_raid"])
	var line := Tuning.EXCITEMENT_DECAY_WALKING / EventInstance.PULSE_MEAN
	for id in every:
		for pulsing: bool in [true, false]:
			for rate: float in [line - 0.1, line + 0.1]:
				var thing := _thing(on_her_lane, rate, _reaching_the_far_lane())
				thing.pulse_length = 5.0 if pulsing else 0.0
				thing.thought_spec = Shipped.rows().by_id(id).thought()
				var net_is_no_rise := (rate * (EventInstance.PULSE_MEAN if pulsing else 1.0)) <= Tuning.EXCITEMENT_DECAY_WALKING
				var expected := SeenCase.Kind.CROSS if crossed_for.has(id) and net_is_no_rise else SeenCase.Kind.KEEP_AWAY
				t.check(_case_of(thing, map) == expected, "'%s' %s at %.1f on the far sidewalk is %s" % [
						id, "pulsing" if pulsing else "steady", rate, SeenCase.id_of(expected)])

## **The pass's net is the sum along the lane, not the field at its nearest point**: a thing whose field falls off with the
## distance (as a row's does: `1 - (d / reach)^2`) is heard loudest where the far lane comes nearest it and less along the rest of the
## lane, so a thing whose nearest point is over the walking decay but whose pass nets no rise is *cross*, and one whose pass nets a
## rise is *keep away*. The thing stands on her own sidewalk, reaching a quarter again as far as the far lane lies from it
## (`_reaching_the_far_lane()`): its field there is 0.36 of the rate at the nearest point and 0.24 of the rate on average over the
## lane inside its reach.
func _test_crossing_reads_the_whole_pass_and_not_the_nearest_point_of_it(t: TestRunner) -> void:
	var map := _street()
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var on_her_lane := _on_her_lane(7)
	# [rate, a beat of this length (zero for a steady thing), expected case, wording]
	var cases: Array[Array] = [
		[20.0, 0.0, SeenCase.Kind.CROSS, "steady, 7.2 at the nearest point and 4.8 on average"],
		[30.0, 0.0, SeenCase.Kind.KEEP_AWAY, "steady, 10.8 at the nearest point and 7.2 on average"],
		[32.0, 5.0, SeenCase.Kind.CROSS, "pulsing, 7.2 at the nearest point once its beat is averaged and 4.8 along the lane"],
		[44.0, 5.0, SeenCase.Kind.KEEP_AWAY, "pulsing, 9.9 at the nearest point once its beat is averaged and 6.6 along the lane"],
	]
	for one in cases:
		var thing := _thing(on_her_lane, float(one[0]), _reaching_the_far_lane())
		thing.loudest_falls_off = true
		thing.pulse_length = float(one[1])
		thing.thought_spec = Shipped.rows().by_id("homeless_yeller").thought()
		t.check(_case_of(thing, map) == one[2], "a falling field %s is %s" % [one[3], SeenCase.id_of(one[2])])

## **A thing that goes away while its thought stands** is given back by the id taken when it was sorted.
func _test_a_thing_that_goes_away_is_still_given_back(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7), 10.0, 1000.0)
	_everywhere(thing, events)
	var things := _walking(map, events, _her(2))
	var found := things.nearest(_all())
	things.spend(found)
	var id := found.id()
	t.check(id == thing.get_instance_id() and found.row() == "events/thing", "it kept its id and its row")
	events.shown.clear()
	thing.free()
	t.check(not found.is_standing(), "it is no longer standing")
	things.give_back(found)
	things.look(_frame(_her(2) + Vector2(0.0, 12.0)))
	t.check(things.nearest(_all()) == null, "giving it back reads no freed event, and a gone thing is not offered")
	events.free()

## **Cross is read on the thing's own street**: where her way turns into the street the thing stands on, the
## far sidewalk to be open is that street's, across from the thing (not the far sidewalk of the street she is
## on before the turn), and she is not across from it until she stands on that far sidewalk.
func _test_a_thing_on_the_street_her_way_turns_into_is_crossed_by_its_own_far_sidewalk(t: TestRunner) -> void:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street()
	map.lay_a_street(Vector2i(p.x - 12, p.y + 4), 12, false)
	map.lay(Vector2i(p.x + 2, p.y + 10), GameEnums.TileType.CROSSING)
	var route := FakeLineRoute.new()
	route.lay(Rect2i(p.x - 12, p.y + 4, 14, 2), 0, Vector2i.RIGHT, true)
	route.lay(Rect2i(p.x, p.y + 6, 2, 18), 14, Vector2i.DOWN, true)
	var her := Lattices.px_at(Vector2(p.x - 3, p.y + 5))
	var bodies_at: Array[Vector2] = [Lattices.px_at(Vector2(p.x + 0.5, p.y + 9)),
			Vector2(_x(p.x + _far() + 1), _her(5).y)]
	var expected: Array[SeenCase.Kind] = [SeenCase.Kind.CROSS, SeenCase.Kind.KEEP_AWAY]
	var wording: Array[String] = ["a body that shuts the far sidewalk of the street she is on before the turn leaves crossing the answer",
			"a body that shuts the far sidewalk of the street the thing stands on does not"]
	var street: FarSidewalk = null
	for k in bodies_at.size():
		var events := _Events.new(Shipped.rows(), EventSurroundings.new())
		var dog := _thing(_on_her_lane(5), 10.0, 100.0)
		var body := _thing(bodies_at[k], 0.0, 0.0)
		body.solid = true
		body.solid_extent = 40.0
		events.bodies.append(body)
		_everywhere(dog, events)
		var things := SeenThings.new(events, map, NearestCrossing.new(map), FakeOpenStreet.new())
		things.begin_walk(route)
		things.look(HintFrame.new(her, Vector2.RIGHT, 0.1, true))
		things.look(HintFrame.new(her + Vector2(4.0, 0.0), Vector2.RIGHT, 0.1, true))
		var found := things.nearest(_all())
		t.check(found != null and found.case() == expected[k], wording[k])
		if k == 0 and found != null:
			street = found.place().street()
		events.free()
		dog.free()
		body.free()
	t.check(street != null and not street.stands_across(her),
			"she is not across the street from it on the street before the turn, however far she is offset from it")
	t.check(street != null and street.stands_across(Vector2(_x(p.x + _far() + 1), _her(5).y)),
			"she is across from it on its far sidewalk")

## **A loud thing is never answered with a crossing onto a sidewalk another thing is loud on**: the dog walker whose
## own field stops short of the far sidewalk is *cross* beside nothing else, and *keep away* once the far sidewalk is in
## the noise of a market stall, so the thought that sends her over the street never lands her in the next noise.
func _test_crossing_is_no_answer_onto_a_far_sidewalk_another_things_noise_is_on(t: TestRunner) -> void:
	var map := _street()
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var answered: Array[SeenCase.Kind] = [SeenCase.Kind.CROSS, SeenCase.Kind.KEEP_AWAY]
	for with_a_stall: bool in [false, true]:
		var events := _Events.new(Shipped.rows(), EventSurroundings.new())
		var dog := _thing(_on_her_lane(7), 10.0, 100.0)
		_everywhere(dog, events)
		var stall: FakeEvent = null
		if with_a_stall:
			stall = _thing(Vector2(_x(Lattices.up().period() + _far() + 1), _her(8).y), 14.0, 64.0)
			_everywhere(stall, events)
		var found := _walking(map, events, _her(2)).nearest(answered)
		var expected := SeenCase.Kind.KEEP_AWAY if with_a_stall else SeenCase.Kind.CROSS
		t.check(found != null and found.case() == expected,
				"the dog walker with %s across the street is %s" % [
				"a stall's noise on the far sidewalk" if with_a_stall else "nothing loud on it", SeenCase.id_of(expected)])
		events.free()
		dog.free()
		if stall != null:
			stall.free()

## **A *not that way* waits from the first look that sorts the thing**: one a loud thing on an open street straight on is
## at its first sort is not offered while a second (the one a thought must stand to be read) has not passed, and is when
## its wait has.
func _test_not_that_way_waits_a_second_from_the_first_sort(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(8), 10.0, 40.0)
	_everywhere(thing, events)
	var things := SeenThings.new(events, map, NearestCrossing.new(map), FakeOpenStreet.new())
	things.begin_walk(_route_that_turns_off_early())
	_look_for(things, _her(2), _reading_looks())
	t.check(things.nearest(_all()) == null, "a thing first sorted not that way is not offered while the second it must stand is not out")
	_look_for(things, _her(2), _looks_to_offer() - _reading_looks())
	var found := things.nearest(_all())
	t.check(found != null and found.case() == SeenCase.Kind.NOT_THAT_WAY, "and is offered when its wait from the first sort is out")
	events.free()
	thing.free()

## **The second is counted from the first look that sorts the thing, in any case, no case included**: one sorted by no case
## for more than a second before it turns *not that way* (loud only from then) is offered at that look.
func _test_the_wait_is_counted_from_the_first_sort_whatever_its_case(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(8), 10.0, 40.0)
	thing.field_peak = 0.0
	_everywhere(thing, events)
	var things := SeenThings.new(events, map, NearestCrossing.new(map), FakeOpenStreet.new())
	things.begin_walk(_route_that_turns_off_early())
	_look_for(things, _her(2), _waited_looks() + 5)
	t.check(things.nearest(_all()) == null, "a quiet thing is offered in no case")
	thing.field_peak = 5.0
	_look_for(things, _her(2), 1)
	var found := things.nearest(_all())
	t.check(found != null and found.case() == SeenCase.Kind.NOT_THAT_WAY,
			"one sorted a second or more before it turns not that way is offered at its first not that way look")
	events.free()
	thing.free()

## **Nor is it counted from first sight**: a thing in view that her way does not reach yet is sorted by no look, and the
## second is counted from the first look her way reaches it.
func _test_the_wait_is_counted_from_the_first_sort_and_not_from_first_sight(t: TestRunner) -> void:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	# The thing stands 64 px down the street past the box her route turns in, its field of 40 px quiet on the box, and her
	# way reaches it from a quarter tile short of the whole of its length (`HerWay.LOOK_PX`) up the street from it.
	var past_the_box := Lattices.across().end_px(2) + 64.0
	var thing := _thing(Vector2(_on_her_lane(0).x, past_the_box), 10.0, 40.0)
	var reached_from := Vector2(_her(0).x, past_the_box - HerWay.LOOK_PX + 8.0)
	_everywhere(thing, events)
	var route := FakeLineRoute.new()
	route.lay(Rect2i(p.x, p.y + 4, 2, 12), 0, Vector2i.DOWN, true)
	route.lay(Rect2i(p.x, p.y + 16, 12, 2), 12, Vector2i.RIGHT, true)
	var things := SeenThings.new(events, map, NearestCrossing.new(map), FakeOpenStreet.new())
	things.begin_walk(route)
	_look_for(things, _her(0), _waited_looks() + 5)
	t.check(things.nearest(_all()) == null, "a thing beyond the ten tiles her way reaches is sorted by no look")
	_look_for(things, reached_from, _reading_looks())
	t.check(things.nearest(_all()) == null, "and once her way reaches it, it waits from that look")
	_look_for(things, reached_from, _looks_to_offer() - _reading_looks())
	t.check(things.nearest(_all()) != null, "and is offered when the second has passed")
	events.free()
	thing.free()

## **Not that way is said only of a thing on the tiles of the street straight on**: the same loud thing standing in the
## junction box beside that street, within a street's width of her sidewalk, is named by no case.
func _test_not_that_way_is_said_only_of_a_thing_on_the_street_straight_on(t: TestRunner) -> void:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	t.check(_not_that_way_case(p.y + 12, FakeOpenStreet.new()) == SeenCase.Kind.NOT_THAT_WAY,
			"a loud thing on the street straight on is not that way")
	t.check(_not_that_way_case(p.y + Lattices.across().period(), FakeOpenStreet.new()) == SeenCase.Kind.NONE,
			"the same thing in the junction box beside the street is named by no case")

## **The street straight on reaches to its far edge, whatever its width**: on the widths the player chose, whose streets up
## are 288 px across, she walks the right sidewalk, its middle 248 px from the far edge, the route turns right at the
## second row, and a thing in the far sidewalk's outer lane, 228 px from her line and 226 down the street from the corner,
## heard 260 px away, is *not that way*.
func _test_the_street_straight_on_is_as_wide_as_its_own_tiles_make_it(t: TestRunner) -> void:
	var map := FakeStreetMap.new(Lattices.the_players_streets())
	map.lay_a_street(Vector2i(17, 22), 24, true)
	var route := FakeLineRoute.new()
	route.lay(Rect2i(22, 22, 2, 1), 0, Vector2i.DOWN, true)
	route.lay(Rect2i(22, 23, 12, 2), 1, Vector2i.RIGHT, true)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(Vector2(628.0, 1090.0), 10.0, 260.0)
	_everywhere(thing, events)
	var things := SeenThings.new(events, map, NearestCrossing.new(map), FakeOpenStreet.new(true))
	things.begin_walk(route)
	_look_for(things, Vector2(856.0, 810.0), _waited_looks() + 2)
	var found := things.nearest(_all())
	t.check(found != null and found.case() == SeenCase.Kind.NOT_THAT_WAY, "a thing in the far lane of the street straight on is not that way")
	events.free()
	thing.free()

## What a beating loud thing in a junction's box is, to her standing at `her_tile` (the middle of the tile) with the route's line
## changing side and going on along her street: the route's line is sorted against, since no sidewalk of hers runs straight
## on from a corner, a box or the carriageway; her own sidewalk straight on would pass the thing by.
func _sorted_standing_on(her_tile: Vector2i, map: FakeStreetMap, thing_tile := Vector2i.ZERO, reach := 100.0) -> SeenCase.Kind:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var route := FakeLineRoute.new()
	var box := _next_box()
	route.lay(Rect2i(p.x, p.y + 4, 2, box - 4), 0, Vector2i.DOWN, true)
	route.lay(Rect2i(p.x + _far(), p.y + box + 8, 2, 6), box - 4, Vector2i.DOWN, true)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var in_box := thing_tile if thing_tile != Vector2i.ZERO else Vector2i(p.x + 3, p.y + box + 2)
	var thing := _thing(map.tile_to_world(in_box), 10.0, reach)
	_everywhere(thing, events)
	var things := SeenThings.new(events, map, NearestCrossing.new(map), FakeOpenStreet.new())
	things.begin_walk(route)
	_look_for(things, map.tile_to_world(her_tile), 2)
	var found := things.nearest(_all())
	events.free()
	thing.free()
	return found.case() if found != null else SeenCase.Kind.NONE

## **A thing is sorted where she stands, only while she stands on a sidewalk tile of a street**: with the route's line changing
## side and going on along her street, she stands on a junction's corner (a sidewalk tile no street runs along), in its box
## (a road tile no street runs along) or on the carriageway (a road tile a street runs along), and a beating thing stands in
## the box. From each it is sorted against the route's line, which its beat reaches (*keep away*), and not against a
## sidewalk of hers straight on, which would pass it (the plan's "never keep away" is for a thing that does not
## reach the line, which this one does, so the setup differs on purpose). The corner fails with the condition as the tile's type alone, the
## carriageway (where the thing is one the line reaches and the carriageway straight on does not) with the street's run alone.
func _test_a_thing_is_sorted_where_she_stands_only_on_a_sidewalk_of_a_street(t: TestRunner) -> void:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street()
	var corner := Vector2i(p.x + 1, p.y + _next_box())
	t.check(map.tile_at(corner) == GameEnums.TileType.SIDEWALK and map.street_runs_along(corner) == Vector2i.ZERO,
			"the corner is a sidewalk tile no street runs along")
	var in_box := Vector2i(p.x + 3, p.y + _next_box() + 1)
	t.check(map.tile_at(in_box) == GameEnums.TileType.ROAD and map.street_runs_along(in_box) == Vector2i.ZERO,
			"the box tile is a road tile no street runs along")
	var road := Vector2i(p.x + 3, p.y + 11)
	t.check(map.tile_at(road) == GameEnums.TileType.ROAD and map.street_runs_along(road) != Vector2i.ZERO,
			"the carriageway tile is a road tile a street runs along")
	t.check(_sorted_standing_on(corner, map) == SeenCase.Kind.KEEP_AWAY,
			"on a junction's corner sidewalk tile a thing in the box is sorted against the route's line")
	t.check(_sorted_standing_on(in_box, map) == SeenCase.Kind.KEEP_AWAY,
			"in the junction's box it is sorted against the route's line")
	# A field reaching half as far as the carriageway she stands on lies from the thing, across the street: the line through
	# the box passes nearer it than that, the carriageway straight on twice as far.
	var half_way_to_her := 0.5 * (_x(p.x + 3.5) - _x(p.x + 0.5))
	t.check(_sorted_standing_on(road, map, Vector2i(p.x, p.y + _next_box() + 2), half_way_to_her) == SeenCase.Kind.KEEP_AWAY,
			"and on the carriageway of the street too, a thing the line reaches and the carriageway straight on does not")

## A thing to cross for on a street with a crosswalk, sorted *cross*: the real `SeenThings` over the stand-in map and
## events, and the thing sorted (at `at`, or by her side). `tweak` is called with the fake thing and the map after the
## sorting, to move or silence the thing; answers whether the real `SeenThings` still holds it to cross for.
func _cross_thing(map: FakeStreetMap, tweak: Callable, at := Vector2.INF) -> bool:
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7) if at == Vector2.INF else at, 20.0, _reaching_the_far_lane())
	thing.loudest_falls_off = true
	thing.thought_spec = Shipped.rows().by_id("homeless_yeller").thought()
	_everywhere(thing, events)
	var things := _walking(map, events, _her(2))
	var found := things.nearest(_all())
	var sorted_cross := found != null and found.case() == SeenCase.Kind.CROSS
	tweak.call(thing, map)
	var still := sorted_cross and things.is_still_to_cross_for(found)
	events.free()
	thing.free()
	return still

## **A thing sorted *cross* is still to cross for until one of three facts turns false**: it is as sorted, it stands on her
## side of the street, its noise reaches her sidewalk, and crossing still answers.
func _test_a_thing_to_cross_for_is_still_to_cross_for_until_one_of_the_three_facts_turns_false(t: TestRunner) -> void:
	var as_sorted := func(_thing: FakeEvent, _map: FakeStreetMap) -> void: pass
	t.check(_cross_thing(_street(), as_sorted), "a thing sorted cross, as it was sorted, is still to cross for")
	var gone_over := func(thing: FakeEvent, _map: FakeStreetMap) -> void:
		thing.body_at = Vector2(_x(Lattices.up().period() + _far() + 1.5), _her(7).y)
	t.check(not _cross_thing(_street(), gone_over), "gone over to the far sidewalk, it is not")
	var quiet := func(thing: FakeEvent, _map: FakeStreetMap) -> void:
		thing.loudest_rate = Tuning.EXCITEMENT_DECAY_WALKING - 1.0
	t.check(not _cross_thing(_street(), quiet), "its noise fallen to the walking decay at her sidewalk, it is not")
	var shut := func(_thing: FakeEvent, map: FakeStreetMap) -> void:
		map.close(Vector2i(Lattices.up().period() + _far(), Lattices.across().period() + 4 + 7))
	t.check(not _cross_thing(_street(), shut), "with the far sidewalk shut abreast of it, crossing no longer answers")
	var loud_on_the_far_side := func(thing: FakeEvent, _map: FakeStreetMap) -> void:
		thing.loudest_rate = 60.0
	t.check(not _cross_thing(_street(), loud_on_the_far_side), "louder, so that a walk on the far sidewalk would raise her meter, it is not")

## **A dog walker walks, and the street's far sidewalk stays where it was sorted**: a thing that has walked 64 px on along
## her sidewalk is still to cross for, its noise read at the lane abreast of where it stands now and not of where it was.
func _test_a_thing_that_walks_on_along_her_sidewalk_is_still_to_cross_for(t: TestRunner) -> void:
	var walked_on := func(thing: FakeEvent, _map: FakeStreetMap) -> void:
		thing.body_at += Vector2(0.0, 64.0)
		thing.position = thing.body_at
	t.check(_cross_thing(_street(), walked_on), "a thing that has walked 64 px on along her sidewalk is still to cross for")
	# Far enough on, with a reach of 120 px, its noise at the lane it was sorted against is under the walking decay, while at
	# the lane abreast of it it is not: only the lane abreast says it is still loud at her sidewalk.
	var walked_far := func(thing: FakeEvent, _map: FakeStreetMap) -> void:
		thing.loudest_reach = 120.0
		thing.body_at += Vector2(0.0, 96.0)
		thing.position = thing.body_at
	t.check(_cross_thing(_street(), walked_far),
			"one that has walked 96 px on, its noise gone at the lane it was sorted against, is still to cross for by the lane abreast of it")

## **The two places a thing may stand that end its arrow, with its noise and the crossing as they were**: a thing that is
## loud at her sidewalk (9 a second, reaching 400 px) but pulses, so that a walk past it on the far sidewalk nets no rise, is
## still to cross for wherever the street's facts of noise and crossing are all there is to ask; it is not once it has gone
## over to the far sidewalk, nor once it has left her side of the street it stood on.
func _test_a_thing_that_has_gone_over_or_left_the_street_is_no_longer_to_cross_for_by_its_place_alone(t: TestRunner) -> void:
	var pulsing_and_loud_far := func(thing: FakeEvent, _map: FakeStreetMap) -> void:
		thing.loudest_rate = 9.0
		thing.loudest_reach = 400.0
		thing.heard = 400.0
		thing.pulse_length = 5.0
	var gone_over := func(thing: FakeEvent, map: FakeStreetMap) -> void:
		pulsing_and_loud_far.call(thing, map)
		thing.body_at = Vector2(_x(Lattices.up().period() + _far() + 1.5), _her(7).y)
		thing.position = thing.body_at
	var left_the_street := func(thing: FakeEvent, map: FakeStreetMap) -> void:
		pulsing_and_loud_far.call(thing, map)
		thing.body_at = _her(7) + Vector2(-200.0, 0.0)
		thing.position = thing.body_at
	t.check(_cross_thing(_street(), pulsing_and_loud_far),
			"loud at her sidewalk, with a pass on the far sidewalk netting no rise, it is still to cross for where it stood")
	t.check(not _cross_thing(_street(), gone_over), "the same thing gone over to the far sidewalk is not, by its place alone")
	var beside := _her(7) + Vector2(-100.0, 0.0)
	t.check(not _cross_thing(_street(), gone_over, beside),
			"nor one that never stood on her side (sorted from an alley beside it), gone over to the far sidewalk")
	t.check(not _cross_thing(_street(), left_the_street),
			"and the same thing that has left her side of the street it stood on is not, by its place alone")

## **A thing that is gone, or has left the street, is no longer to cross for**: a thing the world has retired, and one that
## has turned off her street's across extent (an alley, another street).
func _test_a_thing_that_is_gone_or_has_left_the_street_is_no_longer_to_cross_for(t: TestRunner) -> void:
	var gone := func(thing: FakeEvent, _map: FakeStreetMap) -> void: thing.gone = true
	t.check(not _cross_thing(_street(), gone), "a thing that is gone is not")
	var turned_off := func(thing: FakeEvent, _map: FakeStreetMap) -> void:
		thing.body_at = _her(7) + Vector2(-200.0, 0.0)
	t.check(not _cross_thing(_street(), turned_off), "a thing that has left the street is not")
	var as_sorted := func(_thing: FakeEvent, _map: FakeStreetMap) -> void: pass
	var beside := _her(7) + Vector2(-100.0, 0.0)
	t.check(_cross_thing(_street(), as_sorted, beside),
			"a thing sorted from an alley beside her side, that never stood on the street, has none to leave: still to cross for")
