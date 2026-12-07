extends RefCounted
## `SeenThings`: what she has seen ahead and the case each thing is to her way. A street is laid on a
## stand-in map, the events are a stand-in that shows the fakes set on it and which of them are wholly in
## view, and each thing is a `FakeEvent` that answers the field, the body and the beat the case is
## read from, so no city, no row and no view is built.

## Events that show the things set on them and the ones among them wholly in view.
class _Events extends EventManager:
	var shown: Array[EventInstance] = []
	var whole := {}

	## Overrides EventManager.rows_in_sight.
	func rows_in_sight() -> Array[EventInstance]:
		return shown

	## Overrides EventManager.sees_the_whole_of.
	func sees_the_whole_of(instance: EventInstance) -> bool:
		return whole.has(instance)

	## Overrides EventManager.has_a_body_on.
	func has_a_body_on(_stretch: Rect2) -> bool:
		return false

const ROW_SIZE := 32.0

var _tile := float(Tuning.TILE_SIZE)

func run(t: TestRunner) -> void:
	_test_nothing_is_offered_before_her_first_step(t)
	_test_each_case_is_read_off_the_field_the_body_and_the_beat(t)
	_test_first_sight_is_the_whole_box_or_half_a_second_of_it(t)
	_test_only_what_is_ahead_is_seen(t)
	_test_a_thing_named_by_no_case_is_never_offered(t)
	_test_a_spent_thing_is_not_offered_until_given_back(t)
	_test_the_where_asked_picks_her_sidewalk_or_elsewhere(t)

func _street() -> FakeStreetMap:
	var map := FakeStreetMap.new()
	map.lay_a_street(Vector2i(CityMap.period(), CityMap.period() + 4), 24, true)
	return map

## The middle of her two lanes, `tiles` down the street from its first row.
func _her(tiles: int) -> Vector2:
	return Vector2(float(CityMap.period() + 1) * _tile, float(CityMap.period() + 4 + tiles) * _tile)

func _frame(at: Vector2, delta := 0.1) -> HintFrame:
	return HintFrame.new(at, Vector2.DOWN, delta)

## A thing at `at` that is loud at `rate` within `reach` of itself.
func _thing(at: Vector2, rate: float, reach: float, row := "events/thing") -> FakeEvent:
	var thing := FakeEvent.new()
	thing.position = at
	thing.body_at = at
	thing.box = Rect2(Vector2(-ROW_SIZE, -ROW_SIZE) / 2.0, Vector2(ROW_SIZE, ROW_SIZE))
	thing.field_peak = 5.0 if rate > 0.0 else 0.0
	thing.loudest_rate = rate
	thing.loudest_reach = reach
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

func _all() -> Array[SeenCase.Kind]:
	return [SeenCase.Kind.CROSS, SeenCase.Kind.BETWEEN, SeenCase.Kind.KEEP_AWAY, SeenCase.Kind.NOT_THAT_WAY,
			SeenCase.Kind.FINE_FAR, SeenCase.Kind.FINE_ROOM, SeenCase.Kind.FINE_QUIET]

func _case_of(thing: FakeEvent, map: FakeStreetMap) -> SeenCase.Kind:
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	_everywhere(thing, events)
	var found := _walking(map, events, _her(2)).nearest(_all())
	events.free()
	thing.free()
	return found.case() if found != null else SeenCase.Kind.NONE

func _test_nothing_is_offered_before_her_first_step(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_her(7) + Vector2(-16.0, 0.0), 10.0, 1000.0)
	_everywhere(thing, events)
	var things := SeenThings.new(events, map, NearestCrossing.new(map))
	things.begin_walk(null)
	things.look(_frame(_her(2)))
	things.look(_frame(_her(2)))
	t.check(things.nearest(_all()) == null, "standing where the walk began, nothing is offered, whatever is in view")
	things.look(_frame(_her(2) + Vector2(0.0, 8.0)))
	t.check(things.nearest(_all()) != null, "after her first step, the thing already in view is first seen")
	events.free()
	thing.free()

func _test_each_case_is_read_off_the_field_the_body_and_the_beat(t: TestRunner) -> void:
	var map := _street()
	var on_her_lane := _her(7) + Vector2(-16.0, 0.0)
	t.check(_case_of(_thing(on_her_lane, 0.0, 0.0), map) == SeenCase.Kind.FINE_QUIET,
			"a quiet thing on her sidewalk is fine, quiet")
	t.check(_case_of(_thing(on_her_lane, 3.0, 1000.0), map) == SeenCase.Kind.FINE_ROOM,
			"a loud one whose field is under the walking decay at her furthest lane is fine, with room")
	t.check(_case_of(_thing(on_her_lane, 10.0, 1000.0), map) == SeenCase.Kind.KEEP_AWAY,
			"one that reaches her way with no crosswalk near is keep away")
	var beats := _thing(on_her_lane, 10.0, 1000.0)
	beats.beating = true
	t.check(_case_of(beats, map) == SeenCase.Kind.BETWEEN, "and the same thing with a beat is between")
	var overtaken := _thing(on_her_lane, 10.0, 1000.0)
	overtaken.beating = true
	overtaken.travels = true
	overtaken.travelling_at = Vector2.DOWN * 30.0
	t.check(_case_of(overtaken, map) == SeenCase.Kind.KEEP_AWAY,
			"a beating thing walking the way she goes cannot be passed between its beats: keep away")
	var far := _thing(Vector2(float(CityMap.period() + 5) * _tile - 16.0, _her(7).y), 3.0, 1000.0)
	t.check(_case_of(far, map) == SeenCase.Kind.FINE_FAR, "a loud one on the far sidewalk, short of her way, is fine, far")
	map.lay(Vector2i(CityMap.period() + 2, CityMap.period() + 4 + 6), GameEnums.TileType.CROSSING)
	var across := _thing(on_her_lane, 10.0, 100.0)
	t.check(_case_of(across, map) == SeenCase.Kind.CROSS,
			"one whose field stops short of the far sidewalk, with a crosswalk near and the far side open, is cross")

func _test_first_sight_is_the_whole_box_or_half_a_second_of_it(t: TestRunner) -> void:
	var map := _street()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var thing := _thing(_her(7) + Vector2(-16.0, 0.0), 10.0, 1000.0)
	events.shown.append(thing)
	var her := _her(2)
	var things := _walking(map, events, her)
	t.check(things.nearest(_all()) == null, "a thing only partly in view is not yet seen")
	for i in range(3):
		things.look(_frame(her + Vector2(0.0, 5.0 + i)))
	t.check(things.nearest(_all()) == null, "nor after three tenths of a second")
	for i in range(3):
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
	var behind := _thing(_her(0) + Vector2(-16.0, 0.0), 10.0, 1000.0)
	_everywhere(behind, events)
	t.check(_walking(map, events, _her(5)).nearest(_all()) == null, "a thing behind her is not seen")
	events.free()
	behind.free()

func _test_a_thing_named_by_no_case_is_never_offered(t: TestRunner) -> void:
	var map := _street()
	var at := _her(7) + Vector2(-16.0, 0.0)
	var chaser := _thing(at, 10.0, 1000.0)
	chaser.pursuing = true
	t.check(_case_of(chaser, map) == SeenCase.Kind.NONE, "a thing that chases her is named by no case")
	var car := _thing(at, 10.0, 1000.0)
	car.is_a_car = true
	t.check(_case_of(car, map) == SeenCase.Kind.NONE, "nor a driving car")
	var lethal := _thing(at, 10.0, 1000.0)
	lethal.lethal = true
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
	var thing := _thing(_her(7) + Vector2(-16.0, 0.0), 10.0, 1000.0)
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
	var near := _thing(_her(7) + Vector2(-16.0, 0.0), 3.0, 1000.0)
	var far := _thing(Vector2(float(CityMap.period() + 5) * _tile - 16.0, _her(5).y), 3.0, 1000.0)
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
