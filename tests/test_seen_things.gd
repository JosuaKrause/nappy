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

	## Overrides EventManager.sees_plainly.
	func sees_plainly(instance: EventInstance) -> bool:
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
	_test_a_thing_partly_in_view_is_never_named(t)
	_test_a_thing_she_no_longer_sees_is_not_offered(t)
	_test_a_man_in_a_junctions_box_on_her_way_is_named(t)
	_test_only_what_is_ahead_is_seen(t)
	_test_a_thing_carries_what_its_row_calls_it(t)
	_test_a_thing_named_by_no_case_is_never_offered(t)
	_test_a_spent_thing_is_not_offered_until_given_back(t)
	_test_crossing_is_shut_only_by_a_body_that_leaves_no_room_across(t)
	_test_a_body_far_past_the_noise_does_not_shut_crossing(t)
	_test_nothing_across_the_street_is_named_however_loud(t)
	_test_a_body_from_the_road_that_reaches_her_sidewalk_is_named(t)
	_test_a_thing_on_open_ground_beside_her_sidewalk_is_named(t)
	_test_a_thought_is_still_named_only_while_a_look_names_it_the_same(t)
	_test_what_stands_beside_the_wall_she_faces_is_not_named(t)
	_test_turning_makes_her_look_afresh(t)
	_test_what_she_walks_away_from_at_a_slant_is_not_named(t)
	_test_a_thing_seen_while_she_slants_away_is_named_once_she_goes_straight_on(t)
	_test_a_door_is_on_her_way_seen_whole_ahead_on_her_sidewalk_or_down_her_alley(t)
	_test_nothing_past_where_the_route_turns_off_is_named(t)
	_test_a_thing_that_goes_away_is_still_given_back(t)
	_test_a_thing_seen_carries_its_thought_picture_and_not_its_badge(t)
	_test_a_thing_is_named_only_by_the_cases_its_row_declares(t)
	_test_a_row_is_told_only_by_the_answers_it_declares(t)
	_test_crossing_answers_where_the_pass_on_the_far_sidewalk_nets_no_rise(t)
	_test_crossing_reads_the_whole_pass_and_not_the_nearest_point_of_it(t)
	_test_crossing_is_no_answer_onto_a_far_sidewalk_another_things_noise_is_on(t)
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

## A `SeenThings` that has seen her take her first step at `her` and look.
func _walking(map: FakeStreetMap, events: _Events, her: Vector2) -> SeenThings:
	var things := SeenThings.new(events, map, NearestCrossing.new(map))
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

func _case_of(thing: FakeEvent, map: FakeStreetMap) -> SeenCase.Kind:
	return _case_from(thing, map, _her(2))

## The case of `thing`, all of it in view, as she walks down her sidewalk at `her`; none where it is not named.
func _case_from(thing: FakeEvent, map: FakeStreetMap, her: Vector2) -> SeenCase.Kind:
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	_everywhere(thing, events)
	var found := _walking(map, events, her).nearest()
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
	var found := _walking(map, events, _her(2)).nearest()
	t.check(found != null and found.called() == &"leaf_blower", "the thing is called what its row says")
	events.free()
	thing.free()

func _test_nothing_is_offered_before_her_first_step(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7), 10.0, 1000.0)
	_everywhere(thing, events)
	var things := SeenThings.new(events, map, NearestCrossing.new(map))
	things.begin_walk(null)
	things.look(_frame(_her(2), 0.1, false))
	things.look(_frame(_her(2), 0.1, false))
	t.check(things.nearest() == null, "standing where the walk began, nothing is offered, whatever is in view")
	things.look(_frame(_her(2) + Vector2(0.0, 8.0), 0.1, false))
	t.check(things.nearest() == null,
			"a push that moves her is not her first step: nothing is offered while she does not walk herself")
	things.look(_frame(_her(2) + Vector2(0.0, 8.0), 0.1, true))
	t.check(things.nearest() != null, "after her own first step, the thing already in view is first seen")
	events.free()
	thing.free()

func _test_each_case_is_read_off_the_field_the_body_and_the_beat(t: TestRunner) -> void:
	var map := _street()
	var on_her_lane := _on_her_lane(7)
	t.check(_case_of(_thing(on_her_lane, 3.0, 1000.0), map) == SeenCase.Kind.NONE,
			"a thing whose field is under the walking decay at her furthest lane is named by no case: it is harmless there")
	t.check(_case_of(_thing(on_her_lane, 10.0, 1000.0), map) == SeenCase.Kind.KEEP_AWAY,
			"one that reaches her way with no crosswalk near is keep away")
	var far := _thing(Vector2(_x(Lattices.up().period() + _far() + 0.5), _her(7).y), 3.0, 1000.0)
	t.check(_case_of(far, map) == SeenCase.Kind.NONE, "one on the far sidewalk asks nothing of her and is not named")
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var across := _thing(on_her_lane, 10.0, 100.0)
	t.check(_case_of(across, map) == SeenCase.Kind.CROSS,
			"one whose field stops short of the far sidewalk, with a crosswalk near and the far side open, is cross")

## **A thing partly in view is never named, however long it stands there**: a sliver of a man at the picture's edge is no
## man she sees (the player got the dog walker's thought with no walker visible).
func _test_a_thing_partly_in_view_is_never_named(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7), 10.0, 1000.0)
	events.shown.append(thing)
	var her := _her(2)
	var things := _walking(map, events, her)
	for i in range(30):
		things.look(_frame(her + Vector2(0.0, 5.0 + i)))
		t.check(things.nearest() == null, "a thing only partly in view is not named (look %d)" % i)
	events.whole[thing] = true
	things.look(_frame(her + Vector2(0.0, 40.0)))
	t.check(things.nearest() != null, "and is at the first look with all of it in view")
	events.free()
	thing.free()

## **A thing she no longer sees is not offered**, whatever the last look found, since a look is a tenth of a second old at
## most and a thought that waited for another is asked on every tick: one that has since left the picture, one she has
## turned her back on, one seen whole before and only partly in view now, and one that is gone.
func _test_a_thing_she_no_longer_sees_is_not_offered(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7), 10.0, 1000.0)
	_everywhere(thing, events)
	var her := _her(2)
	var things := _walking(map, events, her)
	t.check(things.nearest() != null, "the thing she sees is offered")
	events.whole.erase(thing)
	t.check(things.nearest() == null, "and not once a part of it has left the picture, before the next look")
	things.look(_frame(her + Vector2(0.0, 8.0)))
	t.check(things.nearest() == null, "nor at the next look, though she saw the whole of it before")
	events.whole[thing] = true
	things.look(_frame(her + Vector2(0.0, 12.0)))
	t.check(things.nearest() != null, "seen again it is offered again")
	things.look(_frame(her + Vector2(0.0, 12.0), 0.01, true, Vector2.UP))
	t.check(things.nearest() == null, "and not on the tick she turns her back on it, standing or walking back")
	things.look(_frame(her + Vector2(0.0, 12.0), 0.1, false, Vector2.UP))
	t.check(things.nearest() == null, "nor while she stands turned away")
	things.look(_frame(her + Vector2(0.0, 12.0), 0.1, false))
	var found := things.nearest()
	t.check(found != null and things.is_in_sight(found), "standing still and facing it she sees it")
	events.shown.clear()
	t.check(not things.is_in_sight(found), "and out of her view a thing found before is not in sight")
	events.free()
	thing.free()

## **A man who paces over a junction toward her is on her way**: he stands on the stripes of a junction's box in line with
## her sidewalk, and is judged against the street of the sidewalk she walks.
func _test_a_man_in_a_junctions_box_on_her_way_is_named(t: TestRunner) -> void:
	var map := _street()
	var rows := _next_box() - 4 + 2
	var tile := Vector2i(Lattices.up().period(), Lattices.across().period() + 4 + rows)
	t.check(map.junction_box_at(tile) != SeenThings.NO_BOX, "the fixture's man stands in a junction's box")
	map.lay(tile, GameEnums.TileType.CROSSING)
	var man := _thing(_on_her_lane(rows), 10.0, 1000.0)
	t.check(_case_from(man, map, _her(rows - 6)) == SeenCase.Kind.KEEP_AWAY, "in line with her sidewalk he is named")
	var beside := _thing(_on_her_lane(rows) + Vector2(4.0 * Tuning.TILE_SIZE, 0.0), 10.0, 1000.0)
	t.check(_case_from(beside, map, _her(rows - 6)) == SeenCase.Kind.NONE, "and not beside it, in the road she does not walk")
	map.lay(tile - Vector2i(0, 4), GameEnums.TileType.CROSSING)
	var in_the_street := _thing(_on_her_lane(rows - 4), 10.0, 1000.0)
	t.check(_case_from(in_the_street, map, _her(rows - 8)) == SeenCase.Kind.NONE,
			"nor on stripes of her street that are in no junction's box")

func _test_only_what_is_ahead_is_seen(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var behind := _thing(_on_her_lane(0), 10.0, 1000.0)
	_everywhere(behind, events)
	t.check(_walking(map, events, _her(5)).nearest() == null, "a thing behind her is not seen")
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
	var found := things.nearest()
	t.check(found != null and found.event() == thing, "the thing is offered")
	things.spend(found)
	t.check(things.nearest() == null, "once spent it is offered no more")
	things.give_back(found)
	t.check(things.nearest() != null, "and again once its thought is given back")
	events.free()
	thing.free()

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
		var found := _walking(map, events, _her(2)).nearest()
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
	var found := _walking(map, events, _her(2)).nearest()
	t.check(found != null and found.case() == SeenCase.Kind.CROSS,
			"a wide body on the far sidewalk before the noise is heard and one ten tiles past it leave crossing the answer")
	events.free()
	dog.free()
	stall.free()
	before.free()

## **A solid body is on her side by what of it lies there, not by where its middle is** (day 2's crash, its middle on the road and
## its body from one frontage to the other): it is named from either sidewalk; one that ends short of her sidewalk is not, nor a thing
## that moves, whatever its shape, since it is where its middle is.
func _test_a_body_from_the_road_that_reaches_her_sidewalk_is_named(t: TestRunner) -> void:
	var map := _street()
	var street := Lattices.up()
	var middle := Vector2((_x(street.period()) + _x(street.period() + street.width())) * 0.5, _her(7).y)
	t.check(map.tile_at(map.world_to_tile(middle)) == GameEnums.TileType.ROAD, "fixture: the crash's middle is on the road")
	var half := street.width_px() * 0.5
	for case: Array in [[half, true, SeenCase.Kind.KEEP_AWAY, "from frontage to frontage"],
			[street.road_px() * 0.5, true, SeenCase.Kind.NONE, "from curb to curb"],
			[half, false, SeenCase.Kind.NONE, "that moves"]]:
		for far: bool in [false, true]:
			var reach: float = case[0]
			var crash := _thing(middle, 10.0, 1000.0)
			crash.shape = GroundShape.band(reach)
			crash.solid_direction = Vector2.RIGHT
			crash.solid = case[1]
			crash.thought_spec = ThoughtSpec.to_avoid()
			var her := _her(2)
			if far:
				her.x = _x(street.period() + _far() + 1)
			t.check(_case_from(crash, map, her) == case[2], "a body %s, walked at on the %s sidewalk, is %s" % [case[3],
					"far" if far else "near", SeenCase.Kind.keys()[case[2]]])

## **A thing on open ground right beside her sidewalk is on her side of the street** (a musician on a square), with nothing between
## but that ground, and is told as one on her sidewalk is, its arrow staying true; one behind a wall there, or on open ground across
## the street, is not named.
func _test_a_thing_on_open_ground_beside_her_sidewalk_is_named(t: TestRunner) -> void:
	var map := _street()
	var first := Lattices.up().period()
	var row := Lattices.across().period() + 4
	map.lay(Vector2i(first + 2, row + 6), GameEnums.TileType.CROSSING)
	for x in range(1, 5):
		for y in range(4, 11):
			map.lay(Vector2i(first - x, row + y), GameEnums.TileType.SQUARE)
			map.lay(Vector2i(first + Lattices.up().width() - 1 + x, row + y), GameEnums.TileType.SQUARE)
	var at := Vector2(_x(first - 1.5), _her(7).y)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var musician := _thing(at, 10.0, 130.0)
	_everywhere(musician, events)
	var things := _walking(map, events, _her(2))
	var found := things.nearest()
	t.check(found != null and found.case() == SeenCase.Kind.CROSS, "a musician on the square beside her sidewalk is to cross for")
	t.check(found != null and things.is_still_to_cross_for(found), "and stays so while he stands there")
	events.free()
	musician.free()
	var over := _thing(Vector2(_x(first + Lattices.up().width() + 1.5), _her(7).y), 10.0, 1000.0)
	t.check(_case_of(over, map) == SeenCase.Kind.NONE, "one on the square across the street is not named")
	for y in range(4, 11):
		map.lay(Vector2i(first - 1, row + y), GameEnums.TileType.BUILDING)
	t.check(_case_of(_thing(at - Vector2(32.0, 0.0), 10.0, 1000.0), map) == SeenCase.Kind.NONE, "nor one behind a wall")

## **A thought that waited could go up again only while a look still names its thing by the same case** (`is_still_named()`).
func _test_a_thought_is_still_named_only_while_a_look_names_it_the_same(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7), 10.0, 1000.0)
	_everywhere(thing, events)
	var things := _walking(map, events, _her(2))
	var found := things.nearest()
	things.spend(found)
	t.check(things.is_still_named(found), "a thing spoken for, ahead on her sidewalk, is still named")
	var across := _frame(Vector2(_x(Lattices.up().period() + _far() + 1), _her(2).y))
	things.look(across)
	t.check(SeenThings.is_ahead(thing.body_position(), across), "fixture: from across the street it is still ahead")
	t.check(not things.is_still_named(found), "and not named")
	things.look(_frame(_her(2)))
	t.check(things.is_still_named(found), "back on her side it is")
	thing.loudest_rate = 0.0
	things.look(_frame(_her(2)))
	t.check(not things.is_still_named(found), "and not once its noise is gone")
	events.free()
	thing.free()

## **A district door is on her way seen whole, ahead, where she walks through it**: a hut on her own sidewalk, a guard at an alley's
## mouth with her in the alley's line facing along it.
func _test_a_door_is_on_her_way_seen_whole_ahead_on_her_sidewalk_or_down_her_alley(t: TestRunner) -> void:
	var map := _AlleyMap.new()
	map.lay_a_street(Vector2i(Lattices.up().period(), Lattices.across().period() + 4), 24, true)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var things := SeenThings.new(events, map, NearestCrossing.new(map))
	things.begin_walk(null)
	var hut := _thing(_her(7), 0.0, 0.0)
	var here := _frame(_her(2))
	t.check(not things.is_a_door_on_her_way(hut, here), "a hut not whole in the picture is not")
	events.whole[hut] = true
	t.check(things.is_a_door_on_her_way(hut, here), "one on her sidewalk ahead, seen whole, is")
	t.check(not things.is_a_door_on_her_way(hut, _frame(_her(2), 0.1, true, Vector2.UP)), "not with her back to it")
	t.check(not things.is_a_door_on_her_way(hut, _frame(_her(2), 0.1, true, Vector2.RIGHT)), "nor as she faces across the street")
	t.check(not things.is_a_door_on_her_way(hut, _frame(_her(2), 0.1, true, Vector2.DOWN.rotated(-deg_to_rad(44.0)))),
			"nor as she slants away from it over the street")
	var far := Vector2(_x(Lattices.up().period() + _far() + 1), _her(2).y)
	t.check(not things.is_a_door_on_her_way(hut, _frame(far)), "nor from the other sidewalk")
	map.alley = Rect2i(Lattices.up().period() - 8, Lattices.across().period() + 4 + 6, 8, 2)
	var mouth := map.tile_rect_to_world(map.alley)
	var guard := _thing(Vector2(mouth.end.x - 16.0, mouth.get_center().y), 0.0, 0.0)
	events.whole[guard] = true
	t.check(not things.is_a_door_on_her_way(guard, _frame(_her(3))), "an alley's guard is not as she walks along the street past his alley")
	var before := Vector2(_her(0).x + 60.0, mouth.get_center().y)
	t.check(things.is_a_door_on_her_way(guard, _frame(before, 0.1, true, Vector2.LEFT)), "he is as she faces into it")
	t.check(not things.is_a_door_on_her_way(guard, _frame(before + Vector2(0.0, 80.0), 0.1, true, Vector2.LEFT)),
			"and not from beside its line")
	events.free()
	hut.free()
	guard.free()

## **What stands in a street beside the wall she faces is not on her way**: from the corner of the street's mouth, off its line, her
## way ahead is a wall and not that street.
func _test_what_stands_beside_the_wall_she_faces_is_not_named(t: TestRunner) -> void:
	var map := _street()
	var row := Lattices.across().period() + 4
	map.lay(Vector2i(Lattices.up().period() - 1, row), GameEnums.TileType.SIDEWALK)
	var at := _on_her_lane(1)
	var beside := Vector2(_x(Lattices.up().period() - 0.4), _her(0).y)
	t.check(_case_from(_thing(at, 10.0, 1000.0), map, _her(0)) == SeenCase.Kind.KEEP_AWAY, "fixture: down her street it is named")
	t.check(_case_from(_thing(at, 10.0, 1000.0), map, beside) == SeenCase.Kind.NONE, "from beside the mouth, facing the wall, it is not")

## **A look is made afresh as she turns to another street line**, however lately she last looked: what it found was sorted against
## the way she faced. A diagonal is no turn yet, and what was found stays found on that tick.
func _test_turning_makes_her_look_afresh(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(3), 10.0, 1000.0)
	_everywhere(thing, events)
	var things := _walking(map, events, _her(2))
	t.check(things.nearest() != null, "fixture: ahead on her sidewalk it is named")
	things.look(_frame(_her(2), 0.01, true, Vector2(-1.0, 1.0).normalized()))
	t.check(things.nearest() != null, "at a diagonal, between two looks, it still is")
	var across := Vector2.DOWN.rotated(deg_to_rad(65.0))
	t.check(SeenThings.is_ahead(_on_her_lane(3), _frame(_her(2), 0.01, true, across)), "fixture: 65 degrees off it is still ahead")
	things.look(_frame(_her(2), 0.01, true, across))
	t.check(things.nearest() == null, "turned to face across the street's line it is not, on that very tick")
	things.look(_frame(_her(2), 0.01))
	t.check(things.nearest() != null, "and turned back it is")
	events.free()
	thing.free()

## Whether a thing at `thing`, loud everywhere and all in view, is named to her at `her`, stepping along `heading` as she looks.
func _is_named(thing: FakeEvent, map: FakeStreetMap, her: Vector2, heading: Vector2) -> bool:
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	_everywhere(thing, events)
	var things := SeenThings.new(events, map, NearestCrossing.new(map))
	things.begin_walk(null)
	things.look(_frame(her, 0.1, true, heading))
	var named := things.nearest() != null
	events.free()
	thing.free()
	return named

## **What she is walking away from is not named, though it is still ahead of her** (inbox #2578: a thought comes only if she has
## to act): over the street at a slant from her sidewalk or from the road, or out onto a square beside it. Slanting where the thing
## is, into the houses that hold her on her sidewalk, or toward a body that lies across the whole street, she still has it to come.
func _test_what_she_walks_away_from_at_a_slant_is_not_named(t: TestRunner) -> void:
	var first := Lattices.up().period()
	var on_the_road := Vector2(_x(first + Lattices.up().road_start() + 0.5), _her(2).y)
	var out := Vector2.DOWN.rotated(-deg_to_rad(44.0))
	var slightly_out := Vector2.DOWN.rotated(-deg_to_rad(20.0))
	var unsteady := Vector2.DOWN.rotated(-deg_to_rad(4.0))
	var into_the_houses := Vector2.DOWN.rotated(deg_to_rad(44.0))
	var cases: Array[Array] = [
		[_her(2), Vector2.DOWN, true, "straight on along her sidewalk"],
		[_her(2), out, false, "from her sidewalk over the street at a slant"],
		[_her(2), slightly_out, false, "from her sidewalk over the street at a small slant"],
		[_her(2), unsteady, true, "straight on with an unsteady finger"],
		[_her(2), into_the_houses, true, "slanting into the houses"],
		[on_the_road, Vector2.DOWN, true, "along the road beside her sidewalk"],
		[on_the_road, out, false, "on the road, slanting on to the far sidewalk"],
		[on_the_road, into_the_houses, true, "on the road, slanting back to her sidewalk"],
	]
	for case in cases:
		var her: Vector2 = case[0]
		var heading: Vector2 = case[1]
		var thing := _thing(Vector2(_x(first + 1.5), _her(8).y), 10.0, 1000.0)
		t.check(SeenThings.is_ahead(thing.body_at, _frame(her, 0.1, true, heading)), "fixture: %s it is ahead of her" % case[3])
		t.check(_is_named(thing, _street(), her, heading) == case[2], "%s a thing on it is %s" % [case[3],
				"named" if case[2] else "not named"])
	var square := _street()
	for x in range(1, 9):
		for y in range(0, 14):
			square.lay(Vector2i(first - x, Lattices.across().period() + 4 + y), GameEnums.TileType.SQUARE)
	t.check(not _is_named(_thing(_her(8), 10.0, 1000.0), square, _her(2), into_the_houses),
			"with a square there in place of the houses she walks out onto it and away from the thing")
	var over_her_line := _thing(Vector2(_x(first + 1.5), _her(8).y), 10.0, 1000.0)
	over_her_line.shape = GroundShape.point(on_the_road.x - over_her_line.body_at.x)
	over_her_line.solid = true
	t.check(not _is_named(over_her_line, _street(), on_the_road, out), "nor on the road is a body that just reaches the line she slants off")
	var crash := _thing(Vector2((_x(first) + _x(first + Lattices.up().width())) * 0.5, _her(8).y), 10.0, 1000.0)
	crash.shape = GroundShape.band(Lattices.up().width_px() * 0.5)
	crash.solid_direction = Vector2.RIGHT
	crash.solid = true
	crash.thought_spec = ThoughtSpec.to_avoid()
	t.check(_is_named(crash, _street(), _her(2), out), "a crash from one frontage to the other is before her whichever side she goes to")

## **A thing that comes into view while she slants away is only put off**: it is named on the tick she goes straight on toward it, and
## one that waits to come back is not named while she slants away.
func _test_a_thing_seen_while_she_slants_away_is_named_once_she_goes_straight_on(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_her(8), 10.0, 1000.0)
	_everywhere(thing, events)
	var things := _walking(map, events, _her(2))
	var found := things.nearest()
	var out := Vector2.DOWN.rotated(-deg_to_rad(44.0))
	things.look(_frame(_her(2), 0.01, true, out))
	t.check(things.nearest() == null and not things.is_still_named(found), "turned to slant over the street, between two looks, it is not")
	things.look(_frame(_her(2), 0.01))
	t.check(things.nearest() != null and things.is_still_named(found), "and it is as she goes straight on again")
	events.free()
	thing.free()

## A map with one alley.
class _AlleyMap extends FakeStreetMap:
	var alley := Rect2i()

	## Overrides CityMap.alley_at.
	func alley_at(tile: Vector2i) -> Rect2i:
		return alley if alley.has_point(tile) else Rect2i()

## How many rows below the first box's first row (`Lattices.game().box_origin(Vector2i.ONE)`) the next junction box down
## her street begins: a period of the streets across.
static func _next_box() -> int:
	return Lattices.across().period()

## **A thing seen carries the picture of a thought about it**, not its badge's: a dog walker's badge draws the
## walker, and the cloud draws the dog.
func _test_a_thing_seen_carries_its_thought_picture_and_not_its_badge(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_on_her_lane(7), 10.0, 1000.0)
	thing.badge_names = [&"events/person"]
	thing.thought_drawn = ThoughtPicture.overlaid([&"events/dog"] as Array[StringName], Vector2(26.0, 20.0))
	_everywhere(thing, events)
	var found := _walking(map, events, _her(2)).nearest()
	t.check(found != null and found.picture() == thing.thought_picture(), "a thing seen carries its thought picture")
	t.check(found != null and found.picture().names() != thing.silhouette(), "and not its badge's")
	events.free()
	thing.free()

## **A row that declares no thought is named by no case, whatever its field** (`ThoughtSpec.none()`), where the same
## thing with a declaration is.
func _test_a_thing_is_named_only_by_the_cases_its_row_declares(t: TestRunner) -> void:
	var map := _street()
	var mute := _thing(_on_her_lane(7), 10.0, 1000.0)
	mute.thought_spec = ThoughtSpec.none()
	t.check(_case_of(mute, map) == SeenCase.Kind.NONE, "a loud thing in her way whose row declares none is named by no case")
	var live := _thing(_on_her_lane(7), 10.0, 1000.0)
	live.thought_spec = ThoughtSpec.to_avoid()
	t.check(_case_of(live, map) == SeenCase.Kind.KEEP_AWAY, "and the same thing is, where its row declares one to avoid")

## **The answers a row declares are the only ones it is told by**, one test a fallback, each through the real row:
## a thing that comes at her faster than she walks is *keep away* and never *cross*, the night raid, the man shouting where the far sidewalk is in his noise, the loudspeaker mast and the
## steam are *keep away*, and a burning building is named by no case.
func _test_a_row_is_told_only_by_the_answers_it_declares(t: TestRunner) -> void:
	var map := _street()
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var on_her_lane := _on_her_lane(7)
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
	var found := things.nearest()
	things.spend(found)
	var id := found.id()
	t.check(id == thing.get_instance_id() and found.row() == "events/thing", "it kept its id and its row")
	events.shown.clear()
	thing.free()
	t.check(not found.is_standing(), "it is no longer standing")
	things.give_back(found)
	things.look(_frame(_her(2) + Vector2(0.0, 12.0)))
	t.check(things.nearest() == null, "giving it back reads no freed event, and a gone thing is not offered")
	events.free()

## **A loud thing is never answered with a crossing onto a sidewalk another thing is loud on**: the dog walker whose
## own field stops short of the far sidewalk is *cross* beside nothing else, and *keep away* once the far sidewalk is in
## the noise of a market stall, so the thought that sends her over the street never lands her in the next noise.
func _test_crossing_is_no_answer_onto_a_far_sidewalk_another_things_noise_is_on(t: TestRunner) -> void:
	var map := _street()
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	for with_a_stall: bool in [false, true]:
		var events := _Events.new(Shipped.rows(), EventSurroundings.new())
		var dog := _thing(_on_her_lane(7), 10.0, 100.0)
		_everywhere(dog, events)
		var stall: FakeEvent = null
		if with_a_stall:
			stall = _thing(Vector2(_x(Lattices.up().period() + _far() + 1), _her(8).y), 14.0, 64.0)
			_everywhere(stall, events)
		var found := _walking(map, events, _her(2)).nearest()
		var expected := SeenCase.Kind.KEEP_AWAY if with_a_stall else SeenCase.Kind.CROSS
		t.check(found != null and found.case() == expected,
				"the dog walker with %s across the street is %s" % [
				"a stall's noise on the far sidewalk" if with_a_stall else "nothing loud on it", SeenCase.id_of(expected)])
		events.free()
		dog.free()
		if stall != null:
			stall.free()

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
	var found := things.nearest()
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

## **What stands across the street asks nothing of her** (inbox #2578), a thing whose noise reaches her own sidewalk
## included: she is not walking into it.
func _test_nothing_across_the_street_is_named_however_loud(t: TestRunner) -> void:
	var map := _street()
	map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var across := Vector2(_x(Lattices.up().period() + _far() + 0.5), _her(7).y)
	t.check(_case_of(_thing(across, 10.0, 1000.0), map) == SeenCase.Kind.NONE, "a loud thing across the street is not named")
	t.check(_case_of(_thing(_on_her_lane(7), 10.0, 100.0), map) == SeenCase.Kind.CROSS,
			"fixture: on her own sidewalk it is a thing to cross for")

## **A street she has not turned into, and the ground straight on past where the route turns off, bring no thought**
## (inbox #2578); without a route the same thing straight on is named.
func _test_nothing_past_where_the_route_turns_off_is_named(t: TestRunner) -> void:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	for case: Array in [[_on_her_lane(14), false, "past the box the route turns in"],
			[Lattices.px_at(Vector2(p.x + 8.5, p.y + 12.5)), false, "on the street the route turns onto"],
			[_on_her_lane(9), true, "short of the turn"]]:
		var at: Vector2 = case[0]
		var is_named: bool = case[1]
		var what: String = case[2]
		var map := _street()
		var events := _Events.new(Shipped.rows(), EventSurroundings.new())
		var thing := _thing(at, 10.0, 1000.0)
		_everywhere(thing, events)
		var things := SeenThings.new(events, map, NearestCrossing.new(map))
		things.begin_walk(_route_that_turns_off())
		things.look(_frame(_her(5)))
		things.look(_frame(_her(5) + Vector2(0.0, 4.0)))
		t.check((things.nearest() != null) == is_named, "a thing %s is %s" % [what, "named" if is_named else "not named"])
		events.free()
		thing.free()
	t.check(_case_of(_thing(_on_her_lane(11), 10.0, 1000.0), _street()) == SeenCase.Kind.KEEP_AWAY,
			"with no route, a thing nine tiles straight on is named")
