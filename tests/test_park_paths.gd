extends RefCounted
## `ParkPaths`, where a park's paths run, on lawns drawn here: a lawn with nothing in it, one with trees in the way, one round
## its sand, one of several blocks, and ones with no room. No map and no picture is needed: it is handed three things.

const LAWN := Rect2(1000.0, 2000.0, 320.0, 320.0)
const BIG := Rect2(500.0, 700.0, 872.0, 848.0)

func run(t: TestRunner) -> void:
	_test_a_bare_lawn_has_four_straight_paths_to_the_largest_place(t)
	_test_a_path_goes_round_what_stands_in_its_way(t)
	_test_a_way_curves_only_where_something_is_in_its_way(t)
	_test_the_paths_of_a_lawn_with_sand_keep_off_it_or_end_at_it(t)
	_test_a_lawn_of_several_blocks_has_its_paths(t)
	_test_a_lawn_with_no_room_has_none(t)

func _tree(at: Vector2) -> Rect2:
	return Rect2(at, Vector2.ZERO).grow(6.0)

func _sides_of(paths: ParkPaths, lawn: Rect2) -> int:
	var sides := {}
	for way in paths.runs():
		var end := way.points()[-1]
		if way.ends_at_the_sand():
			continue
		sides[Vector2i(int(end.x == lawn.end.x) - int(end.x == lawn.position.x),
				int(end.y == lawn.end.y) - int(end.y == lawn.position.y))] = true
	return sides.size()

func _curves(paths: ParkPaths) -> int:
	var curves := 0
	for way in paths.runs():
		curves += way.curves()
	return curves

## What every lawn's paths hold: nothing stands on them or in the round place, they keep off the sand, and none turns a corner:
## each length runs straight toward the way's own side or is one of the curves there are pictures of, the first and the last
## straight.
func _check_they_are_clear(t: TestRunner, paths: ParkPaths, things: Array[Rect2], sand: Rect2, named: String) -> void:
	var half: Vector2 = ParkPaths.PLACES[paths.place()]
	var in_the_way := 0
	var corners := 0
	var on_the_sand := 0
	for thing in things:
		in_the_way += int(((thing.get_center() - paths.meets()) / half).length() < 1.0)
	for way in paths.runs():
		var points := way.points()
		var side := Vector2(way.toward())
		for index in range(1, points.size()):
			var gone := points[index] - points[index - 1]
			var along := gone.dot(side)
			var aside := absf(gone.dot(Vector2(side.y, side.x)))
			var pictured: bool = ParkPaths.CURVES.has(int(aside)) and ParkPaths.CURVES[int(aside)] == int(along)
			corners += int(along <= 0.0 or aside > 0.0 and (not pictured or index == 1 or index == points.size() - 1))
		for gravel in way.ground():
			for thing in things:
				in_the_way += int(gravel.intersects(thing))
			on_the_sand += int(sand.has_area() and gravel.intersects(sand))
	t.check(in_the_way == 0, "%s: nothing stands on a path or in the round place (%d)" % [named, in_the_way])
	t.check(corners == 0, "%s: a path runs straight or in a soft curve and turns no corner (%d)" % [named, corners])
	t.check(on_the_sand == 0, "%s: no path lies on the sand (%d)" % [named, on_the_sand])

func _test_a_bare_lawn_has_four_straight_paths_to_the_largest_place(t: TestRunner) -> void:
	var paths := ParkPaths.new(LAWN, Rect2(), [])
	t.check(paths.place() == &"large" and paths.meets() == LAWN.get_center(), "the largest round place is in the lawn's middle")
	t.check(_sides_of(paths, LAWN) == 4 and _curves(paths) == 0 and paths.openings().size() == 4,
			"and a straight path joins it to each side")

func _test_a_path_goes_round_what_stands_in_its_way(t: TestRunner) -> void:
	var things: Array[Rect2] = [_tree(LAWN.get_center() + Vector2(4.0, -120.0)), _tree(LAWN.get_center() + Vector2(-125.0, 0.0))]
	var paths := ParkPaths.new(LAWN, Rect2(), things)
	_check_they_are_clear(t, paths, things, Rect2(), "two trees in the way")
	t.check(_sides_of(paths, LAWN) == 4, "and every side is still joined (%d)" % _sides_of(paths, LAWN))

## A row of trees across the northern part of the lawn's western half: a way north goes past its end, and every other side is
## free.
func _test_a_way_curves_only_where_something_is_in_its_way(t: TestRunner) -> void:
	var things: Array[Rect2] = []
	for column in 14:
		things.append(_tree(BIG.position + Vector2(20.0 + 38.0 * column, 120.0)))
	var paths := ParkPaths.new(BIG, Rect2(), things)
	_check_they_are_clear(t, paths, things, Rect2(), "a row of trees")
	for way in paths.runs():
		t.check(way.toward() == Vector2i.UP or way.curves() == 0, "a way toward %s, where nothing stands, is straight (%d curves)"
				% [way.toward(), way.curves()])
	t.check(_sides_of(paths, BIG) == 4, "and it still comes out at every side (%d)" % _sides_of(paths, BIG))

func _test_the_paths_of_a_lawn_with_sand_keep_off_it_or_end_at_it(t: TestRunner) -> void:
	var sand := Rect2(LAWN.position + Vector2.ONE * 96.0, Vector2.ONE * 128.0)
	var paths := ParkPaths.new(LAWN, sand, [])
	_check_they_are_clear(t, paths, [], sand, "sand in the middle")
	t.check(_sides_of(paths, LAWN) == 4, "every side is joined (%d)" % _sides_of(paths, LAWN))
	t.check(paths.runs().any(func(way: ParkPaths.Way) -> bool: return way.ends_at_the_sand()),
			"and the round place has a path to the sand")

func _test_a_lawn_of_several_blocks_has_its_paths(t: TestRunner) -> void:
	var things: Array[Rect2] = []
	# A tree each 160 px, every other row half a step along, so that no way from the middle is straight.
	for row in 5:
		for column in 6:
			things.append(_tree(BIG.position + Vector2(36.0 + 160.0 * column - 80.0 * (row % 2), 24.0 + 200.0 * row)))
	var paths := ParkPaths.new(BIG, Rect2(), things)
	t.check(paths.place() != &"", "a lawn of four blocks set with trees has a round place")
	_check_they_are_clear(t, paths, things, Rect2(), "four blocks")
	t.check(_sides_of(paths, BIG) == 4 and _curves(paths) > 0, "and its four sides are joined, round the trees (%d sides, %d curves)"
			% [_sides_of(paths, BIG), _curves(paths)])

func _test_a_lawn_with_no_room_has_none(t: TestRunner) -> void:
	var things: Array[Rect2] = []
	for row in 8:
		for column in 8:
			things.append(_tree(LAWN.position + Vector2(20.0 + 40.0 * column, 20.0 + 40.0 * row)))
	for lawn: Rect2 in [LAWN, Rect2(LAWN.position, Vector2(96.0, 64.0))]:
		var paths := ParkPaths.new(lawn, Rect2(), things)
		t.check(paths.place() == &"" and paths.runs().is_empty(), "a lawn of %s px with a tree each 40 px has no paths" % lawn.size)
