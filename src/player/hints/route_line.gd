class_name RouteLine
extends RefCounted
## **The tutorial route's line as one polyline**, laid once per walk from the route's own ground
## (`TutorialRoute.line_ground()`: the sidewalk she walks along each lesson street, every junction box and
## the end cell): the middle of the two lanes of each lesson street's line sidewalk, and at each junction box
## the corner the line turns at (a street that goes on straight needs none). The doorstep's street is not
## on it, so a walk's first block has no route line and `HerWay` runs straight on there. A route with no
## ground lays nothing. *Derived once and handed around*: `SeenThings` asks it each look.

var _points := PackedVector2Array()
## How far from the line she can stand and still be on the route: the widest street's width
## (`StreetLattice.widest_street_px()`), since the route runs along either kind.
var _off_the_line_px: float

## The line of `route` through a city on `lattice`.
func _init(route: TutorialRoute, lattice: StreetLattice) -> void:
	_points = _lay(route, lattice)
	_off_the_line_px = lattice.widest_street_px()

## Whether the route has no line.
func is_empty() -> bool:
	return _points.size() < 2

## The line from the point of it nearest `at`, for `length` pixels or to its end; empty where `at` is
## farther than the widest street is wide from it (she is not on the route's streets).
func from(at: Vector2, length: float) -> PackedVector2Array:
	if is_empty():
		return PackedVector2Array()
	var best := INF
	var index := 0
	var start := _points[0]
	for i in range(0, _points.size() - 1):
		var closest := Geometry2D.get_closest_point_to_segment(at, _points[i], _points[i + 1])
		if at.distance_to(closest) < best:
			best = at.distance_to(closest)
			index = i
			start = closest
	if best > _off_the_line_px:
		return PackedVector2Array()
	var way := PackedVector2Array([start])
	var left := length
	var last := start
	for i in range(index + 1, _points.size()):
		var piece := last.distance_to(_points[i])
		if piece >= left:
			way.append(last + (_points[i] - last).normalized() * left)
			return way
		way.append(_points[i])
		left -= piece
		last = _points[i]
	return way

## One centre per step of the route, with a corner added where the line turns in a junction box: a step
## holding a whole box's tiles, `lattice.box_size()` of them, where a street's step has its sidewalk's lanes and the end cell's is
## smaller than any box.
func _lay(route: TutorialRoute, lattice: StreetLattice) -> PackedVector2Array:
	var box := lattice.box_size()
	var by_step := {}
	var ground := route.line_ground()
	for key: Variant in ground.keys():
		var tile: Vector2i = key
		var step := route.steps_along(tile)
		if step < 0:
			continue
		if not by_step.has(step):
			by_step[step] = []
		var tiles: Array = by_step[step]
		tiles.append(tile)
	var steps: Array = by_step.keys()
	steps.sort()
	var centres := PackedVector2Array()
	var is_a_box: Array[bool] = []
	var ways: Array[Vector2i] = []
	for step: int in steps:
		var tiles: Array = by_step[step]
		var centre := Vector2.ZERO
		for tile: Vector2i in tiles:
			centre += lattice.grid().middle_of(tile)
		centres.append(centre / float(tiles.size()))
		is_a_box.append(tiles.size() >= box.x * box.y)
		var first: Vector2i = tiles[0]
		ways.append(route.way_on(first))
	var line := PackedVector2Array()
	for i in centres.size():
		if not is_a_box[i]:
			line.append(centres[i])
			continue
		if i == 0 or i == centres.size() - 1:
			line.append(centres[i])
			continue
		var into := ways[i - 1]
		var out := ways[i]
		if into == out or into == Vector2i.ZERO or out == Vector2i.ZERO:
			continue
		var entry := centres[i - 1]
		var exit := centres[i + 1]
		line.append(Vector2(exit.x, entry.y) if into.x != 0 else Vector2(entry.x, exit.y))
	return line
