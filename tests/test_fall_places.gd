extends RefCounted
## **Where a wall can fall into a street** (`FallPlaces`): each side of a street comes first as often as the others however few places
## it has, every place is tried once, and a house that lost a wall offers no other that day.

const STREET := Vector3i(1, 2, 0)

func run(t: TestRunner) -> void:
	_test_the_side_with_one_place_comes_first_as_often(t)
	_test_every_place_is_tried_once(t)
	_test_a_house_loses_one_wall_a_day(t)

## Five places for the west wall of one house and one for the east wall of the house across the street, at the middle of the first.
func _places() -> FallPlaces:
	var places := FallPlaces.new()
	for n in 5:
		places.add(STREET, WallFall.new(Rect2i(10, 0, 8, 9), WallFall.Wall.WEST, Vector2(100.0, 16.0 * n), 2, 1))
	places.add(STREET, WallFall.new(Rect2i(0, 0, 4, 9), WallFall.Wall.EAST, Vector2(100.0, 0.0), 2, 1))
	return places

func _test_the_side_with_one_place_comes_first_as_often(t: TestRunner) -> void:
	var first: Dictionary[WallFall.Wall, int] = {}
	for pick in 100:
		var side := _places().on(STREET, pick)[0].side()
		first[side] = first.get(side, 0) + 1
	t.check(first == ({WallFall.Wall.WEST: 50, WallFall.Wall.EAST: 50} as Dictionary[WallFall.Wall, int]),
			"the side with one place and the side with five are asked first equally often (%s)" % first)
	t.check(_places().on(Vector3i(5, 5, 1), 3).is_empty(), "a street no house stands at has none")

func _test_every_place_is_tried_once(t: TestRunner) -> void:
	for pick in 12:
		var tried := {}
		for fall in _places().on(STREET, pick):
			tried["%s %s" % [fall.side(), fall.middle()]] = true
		t.check(tried.size() == 6 and _places().on(STREET, pick).size() == 6, "pick %d tries each of the six once (%d)" % [pick, tried.size()])

func _test_a_house_loses_one_wall_a_day(t: TestRunner) -> void:
	var places := _places()
	t.check(places.fallen().is_empty(), "none lies in a street before one is let fall")
	var fall := places.on(STREET, 0)[0]
	places.let_fall(fall)
	t.check(places.fallen() == ([fall] as Array[WallFall]), "the one let fall does")
	var left := places.on(STREET, 0)
	t.check(not left.is_empty() and not left.any(func(other: WallFall) -> bool: return other.lot_of_the_house() == fall.lot_of_the_house()),
			"and its house offers no other wall, where the house across the street still does (%d)" % left.size())
