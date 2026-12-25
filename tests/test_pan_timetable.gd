extends RefCounted
## `PanTimetable`: the cars of a camera's way, laid out before it begins. The way is a straight line whose clock the suite
## turns (`FakeCameraWay`), over the streets of `StreetMap.full()`, plain state, and every tile of them is open but the ones
## a case shuts (`FakeSurveyor`, through a real `LanePlaces`, which only keeps its answers).

const SECONDS := 12.0
## The room in a lane the timetable is given, in px.
const ROOM := 300.0

var _map: CityMap

func run(t: TestRunner) -> void:
	_map = StreetMap.full()
	_test_the_picture_has_cars_the_whole_way_and_they_come_in_from_outside(t)
	_test_each_entry_is_handed_out_once_at_its_moment(t)
	_test_a_way_cut_short_has_no_car_left(t)
	_test_two_seeds_lay_out_two_ways_and_one_seed_the_same(t)
	_test_none_drives_over_what_is_shut(t)
	_test_a_shot_with_no_room_has_no_cars(t)

## Up a street, a block aside from the main road, as fast as the opening shot goes.
func _way() -> FakeCameraWay:
	var from := Vector2(_map.lattice().streets(true).middle_px(3), _map.world_size().y - 1200.0)
	return FakeCameraWay.new(from, Vector2(0.0, -OpeningShot.TRAVEL_SPEED), SECONDS)

func _timetable(way: CameraWay, seed_value := 1, closed: Array[int] = []) -> PanTimetable:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return PanTimetable.new(_map.lattice(), LanePlaces.new(_map, FakeSurveyor.new(_map.world_size().y, closed)), way, ROOM, rng)

func _all_of(timetable: PanTimetable) -> Array[PanTimetable.Entry]:
	var found: Array[PanTimetable.Entry] = []
	for tick in ceili(SECONDS * 30.0):
		var entry := timetable.next(float(tick) / 30.0)
		while entry != null:
			found.append(entry)
			entry = timetable.next(float(tick) / 30.0)
	return found

## The lanes that cross the picture say how many cars there is room for in it: at a moment with two of them, one in each. So
## it is never without one, and holds as many as are asked for in the mean.
func _test_the_picture_has_cars_the_whole_way_and_they_come_in_from_outside(t: TestRunner) -> void:
	var timetable := _timetable(_way())
	var entries := _all_of(timetable)
	var fewest := entries.size()
	var sum := 0
	var moments := roundi(SECONDS / PanTimetable.MOMENT)
	for moment in moments:
		var seconds := float(moment) * PanTimetable.MOMENT
		var shown := 0
		for entry in entries:
			shown += int(entry.since() <= seconds and timetable.picture_at(seconds).has_point(entry.point_at(seconds)))
		fewest = mini(fewest, shown)
		sum += shown
	t.check(fewest >= 1 and sum >= PanTimetable.CARS_IN_VIEW * moments,
			"there is a car in the picture at every moment, and enough in the mean (%d at the fewest, %.1f)"
			% [fewest, float(sum) / float(moments)])
	var seen := 0
	for entry in entries:
		seen += int(entry.since() > 0.0 and not timetable.is_unseen(entry.point_at(entry.since()), entry.since()))
	t.check(seen == 0, "and none but those the way begins with is put down in sight (%d of %d)" % [seen, entries.size()])

func _test_each_entry_is_handed_out_once_at_its_moment(t: TestRunner) -> void:
	var timetable := _timetable(_way())
	var early := 0
	var twice := 0
	var given: Array[PanTimetable.Entry] = []
	for tick in 200:
		var now := float(tick) / 30.0
		var entry := timetable.next(now)
		if entry != null:
			early += int(entry.since() > now)
			twice += int(given.has(entry))
			given.append(entry)
	t.check(given.size() > 4 and early == 0 and twice == 0,
			"%d entries come, none before its moment (%d) and none again (%d)" % [given.size(), early, twice])

func _test_a_way_cut_short_has_no_car_left(t: TestRunner) -> void:
	t.check(_timetable(_way()).next(SECONDS) == null, "with the clock at the way's end none is handed out")

func _test_two_seeds_lay_out_two_ways_and_one_seed_the_same(t: TestRunner) -> void:
	var laid_out := func(seed_value: int) -> Array:
		return _all_of(_timetable(_way(), seed_value)).map(
				func(entry: PanTimetable.Entry) -> Vector2: return entry.point_at(entry.since()))
	var first: Array = laid_out.call(1)
	t.check(first == laid_out.call(1), "one seed lays out one way")
	t.check(first != laid_out.call(2), "and another seed another")

func _test_none_drives_over_what_is_shut(t: TestRunner) -> void:
	var along := _map.lattice().cross_streets(true)
	var tile := along.coordinate_at(_map.world_size().y - 2400.0)
	var over := 0
	var up := 0
	for entry in _all_of(_timetable(_way(), 1, [tile])):
		if entry.lane().is_vertical():
			var one := along.coordinate_at(entry.along_at(entry.since()))
			var other := along.coordinate_at(entry.along_at(entry.leaves()))
			up += 1
			over += int(mini(one, other) <= tile and maxi(one, other) >= tile)
	t.check(up > 0 and over == 0, "no car's way to the picture and through it goes over a shut tile (%d of %d)" % [over, up])

func _test_a_shot_with_no_room_has_no_cars(t: TestRunner) -> void:
	var way := _way()
	way.have_no_room()
	t.check(_all_of(_timetable(way)).is_empty(), "where the shot has room for none there is none")
