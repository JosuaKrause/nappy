extends RefCounted
## `Navigator.path_round()`, the way outside a rect or along its edge row, which a walker that must
## keep off the rect is laid by. A yard of sidewalk drawn by hand with a rect in it, on square tiles of
## `Tuning.TILE_SIZE` (`Lattices.square_tiles()`), which the cases' pixels are worked out on (the
## navigator is the real one over that map: what is held is the choice between its two searches, so the slack's
## limit is built where it is exact, from the two ways' own lengths).

const TILE := float(Tuning.TILE_SIZE)
const SIZE := Vector2i(40, 24)
const FROM := Vector2i(8, 12)
const TO := Vector2i(23, 12)
## The rect the way keeps off, in the middle of the yard: the straight way across it is shut.
const PARK := Rect2i(10, 8, 12, 8)

func run(t: TestRunner) -> void:
	_test_the_slacks_limit_is_exact(t)
	_test_a_rect_with_no_way_outside_gives_the_edge_row(t)
	_test_the_same_rect_for_both_asks_the_way_outside(t)

func _yard() -> CityMap:
	var map := CityMap.new(Lattices.square_tiles(), SIZE)
	map.fill_rect(Rect2i(Vector2i.ZERO, SIZE), GameEnums.TileType.SIDEWALK)
	return map

func _centre(tile: Vector2i) -> Vector2:
	return (Vector2(tile) + Vector2(0.5, 0.5)) * TILE

func _length_of(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total

## A way outside the rect that is longer than the edge row's by exactly the slack is the way outside;
## a pixel more than the slack and it gives way to the edge row; with room to spare it is outside
## and with none at all it is the edge row's (the two ways differ, which is checked).
func _test_the_slacks_limit_is_exact(t: TestRunner) -> void:
	var navigator := Navigator.new(_yard())
	var walker := Mover.on_foot()
	var from := _centre(FROM)
	var to := _centre(TO)
	var inner := PARK.grow(-1)
	var outside := navigator.path(from, to, walker, PARK)
	var by_the_edge := navigator.path(from, to, walker, inner)
	var extra := _length_of(outside) - _length_of(by_the_edge)
	t.check(extra > 0.0 and extra <= 4.0 * TILE and outside != by_the_edge,
			"the way outside is a little longer than the edge row's (%.0fpx)" % extra)
	t.check(navigator.path_round(from, to, walker, PARK, inner, extra) == outside,
			"longer by exactly the slack, the way outside is laid")
	t.check(navigator.path_round(from, to, walker, PARK, inner, extra - 1.0) == by_the_edge,
			"longer by a pixel more than the slack, the edge row's is")
	t.check(navigator.path_round(from, to, walker, PARK, inner, extra + 1.0) == outside,
			"a pixel of room more, the way outside again")
	t.check(navigator.path_round(from, to, walker, PARK, inner, 100.0 * TILE) == outside,
			"with room to spare it is the way outside")
	t.check(navigator.path_round(from, to, walker, PARK, inner, 0.0) == by_the_edge,
			"with none it is the edge row's")

## Where the rect spans the whole yard no way goes outside it, and the edge row's way is the only one.
func _test_a_rect_with_no_way_outside_gives_the_edge_row(t: TestRunner) -> void:
	var navigator := Navigator.new(_yard())
	var walker := Mover.on_foot()
	var across := Rect2i(10, 0, 12, SIZE.y)
	var inner := across.grow(-1)
	var by_the_edge := navigator.path(_centre(FROM), _centre(TO), walker, inner)
	t.check(navigator.path(_centre(FROM), _centre(TO), walker, across).is_empty()
			and not by_the_edge.is_empty(), "a rect across the yard has no way outside and an edge row's")
	t.check(navigator.path_round(_centre(FROM), _centre(TO), walker, across, inner, 4.0 * TILE)
			== by_the_edge, "and the edge row's is the way given")

## With no edge row apart from the rect (`inner` the rect itself) the way outside is asked alone.
func _test_the_same_rect_for_both_asks_the_way_outside(t: TestRunner) -> void:
	var navigator := Navigator.new(_yard())
	var walker := Mover.on_foot()
	var outside := navigator.path(_centre(FROM), _centre(TO), walker, PARK)
	t.check(not outside.is_empty() and navigator.path_round(_centre(FROM), _centre(TO), walker, PARK,
			PARK, 0.0) == outside, "the way outside, whatever the slack")
