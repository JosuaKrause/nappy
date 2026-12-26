extends RefCounted
## **Where a wall can fall into a street** (`FallPlaces`): each side of a street comes first as often as the others however few places
## it has, every place is tried once, and a heap in a street is told from the one that would lie at the same middle off the house
## across it.

const STREET := Vector3i(1, 2, 0)

func run(t: TestRunner) -> void:
	_test_the_side_with_one_place_comes_first_as_often(t)
	_test_every_place_is_tried_once(t)
	_test_a_heap_is_told_from_the_one_across_the_street(t)

## Two walls to the west of a street's house and one to the east, the last of them at the middle of the first.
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

func _test_a_heap_is_told_from_the_one_across_the_street(t: TestRunner) -> void:
	var places := _places()
	for side: WallFall.Wall in [WallFall.Wall.WEST, WallFall.Wall.EAST]:
		var found := places.whose_heap_is_at(Vector2(100.0, 0.0), WallFall.heap_of(side, 1))
		t.check(found != null and found.side() == side, "the heap of the %s wall is found as that wall's" % WallFall.word_for(side))
	t.check(places.whose_heap_is_at(Vector2(100.0, 0.0), WallFall.heap_of(WallFall.Wall.WEST, 2)) == null, "and none in another color of brick")
	t.check(places.whose_heap_is_at(Vector2(100.0, 7.0), WallFall.heap_of(WallFall.Wall.WEST, 1)) == null, "nor where none could lie")
