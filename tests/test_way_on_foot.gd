extends RefCounted
## `WayOnFoot`: which way some ground lies from a tile on foot, which the wrong-way arrow and the walk home's arrow
## are read from. How the one step is chosen and that it is always one nearer is held over the route's ground in
## `test_way_to_route.gd`; here is the whole walk (`walk_from()`), and that ground forgotten has no way.
##
## **The field is swept over the map's own tile grid** (`CityMap.walk_field_from()`), so the ground is a real
## `CityMap` of streets (`StreetMap.full()`), as it is there.

func run(t: TestRunner) -> void:
	_test_a_walk_starts_out_the_way_it_is_told_and_goes_straight_on(t)
	_test_ground_forgotten_has_no_way(t)

func _box(junction: Vector2i) -> Rect2i:
	return Lattices.game().box_rect(junction)

## A walk to the tiles of the box at junction (2, 2), on `map`.
func _to_the_box(map: CityMap) -> WayOnFoot:
	var way := WayOnFoot.new(map)
	way.lead_to(map.rect_tiles(_box(Vector2i(2, 2))), {})
	return way

## A lawn on the block south-east of the box leads to it as well up as left: the walk starts out the way it is told
## where that is one of the two, goes straight on, and is as long as the field says either way.
func _test_a_walk_starts_out_the_way_it_is_told_and_goes_straight_on(t: TestRunner) -> void:
	var map := StreetMap.full()
	var box := _box(Vector2i(2, 2))
	var lawn := Rect2i(box.end, Vector2i(5, 5))
	map.fill_rect(lawn, GameEnums.TileType.PARK)
	var way := _to_the_box(map)
	var from := lawn.position + Vector2i(2, 3)
	var up := way.walk_from(from, Vector2i.UP)
	var left := way.walk_from(from, Vector2i.LEFT)
	t.check(up.slice(0, 4) == ([from + Vector2i(0, -1), from + Vector2i(0, -2), from + Vector2i(0, -3), from + Vector2i(0, -4)] as Array[Vector2i]),
			"told up, it goes up as far as it can (%s)" % [up])
	t.check(left.slice(0, 3) == ([from + Vector2i(-1, 0), from + Vector2i(-2, 0), from + Vector2i(-3, 0)] as Array[Vector2i]),
			"told left, left (%s)" % [left])
	for walk: Array[Vector2i] in [up, left, way.walk_from(from, Vector2i.DOWN), way.walk_from(from, Vector2i.ZERO)]:
		t.check(walk.size() == way.steps_from(from) and box.has_point(walk.back()) and _is_unbroken(from, walk),
				"every walk is a shortest one, tile by tile to the box, one told a way that leads off included (%s)" % [walk])
	t.check(way.walk_from(box.position, Vector2i.LEFT).is_empty(), "on the ground itself there is no walk")

func _is_unbroken(from: Vector2i, walk: Array[Vector2i]) -> bool:
	var at := from
	for next in walk:
		if (next - at).length_squared() != 1:
			return false
		at = next
	return true

func _test_ground_forgotten_has_no_way(t: TestRunner) -> void:
	var map := StreetMap.full()
	var way := _to_the_box(map)
	var beside := _box(Vector2i(2, 2)).end + Vector2i(3, -1)
	t.check(way.steps_from(beside) == 4 and way.toward(beside, Vector2.ZERO) == Vector2i.LEFT, "a way while it is led there")
	way.forget()
	t.check(way.steps_from(beside) < 0 and way.toward(beside, Vector2.ZERO) == Vector2i.ZERO
			and way.walk_from(beside, Vector2i.LEFT).is_empty(), "and none once it is forgotten")
