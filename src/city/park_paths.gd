class_name ParkPaths
extends RefCounted
## **The paths of one park as they are drawn**: a round place, and ways out of it to the sides of the lawn. Where they lie is
## worked out by `ParkLayout`, which lays the rest of the park beside them; this holds what was found and answers what the
## ground's drawing and the park's things ask of it. She walks on the grass as on the gravel, so paths move nothing.
##
## **A way turns no corner**: it runs straight toward its side, and where it swings aside it does so in a long, soft curve
## (`CURVES`). A park with no room for paths has none (`place()` is empty).

## Half a path's width, and a hair more than half its depth.
const HALF := 21.0
## **The curves a path may take: how far aside each goes, by px, and over what length**, so none is steeper than two to three.
## Each has its pictures.
const CURVES := {24: 72, 56: 112, 104: 152}
## Half of each round place each way, by its name, the largest first.
const PLACES := {&"large": Vector2(84.0, 60.0), &"middle": Vector2(64.0, 46.0), &"small": Vector2(46.0, 32.0)}
## How far past its rim the round place widens softly into a way, and how wide it is there to each side of the way's middle.
const WIDENS := 16.0
const WIDE := 33.0

## How far apart the pieces are that `ground()` gives a curve and the round place in.
const _STEP := 8.0

## One way: the points it runs through, from the middle of the round place to the lawn's edge. Between two points that lie straight before each
## other it is straight, and between any other two it is a curve of `CURVES`. Its first and its last length are straight.
class Way extends RefCounted:
	var _points: PackedVector2Array

	func _init(through: PackedVector2Array) -> void:
		_points = through

	func points() -> PackedVector2Array:
		return _points

	## The side of the lawn it runs toward.
	func toward() -> Vector2i:
		return Vector2i((_points[-1] - _points[-2]).sign())

	## How many curves it has.
	func curves() -> int:
		var found := 0
		for index in range(1, _points.size()):
			found += int(_points[index - 1].x != _points[index].x and _points[index - 1].y != _points[index].y)
		return found

	## Its straight lengths, each the whole of the gravel there.
	func straights() -> Array[Rect2]:
		var found: Array[Rect2] = []
		var side := Vector2(toward().abs())
		var beside := (Vector2.ONE - side) * HALF
		for index in range(1, _points.size()):
			if ((_points[index] - _points[index - 1]) * (Vector2.ONE - side)).is_zero_approx():
				found.append(Rect2(_points[index - 1], Vector2.ZERO).expand(_points[index]).grow_individual(beside.x, beside.y,
						beside.x, beside.y))
		return found

	## The ground its gravel lies on: a rectangle to each straight length, and one to every few px of a curve.
	func ground() -> Array[Rect2]:
		var found: Array[Rect2] = []
		var side := Vector2(toward()).abs()
		var half := Vector2.ONE * (HALF - 1.0)
		for index in range(1, _points.size()):
			var from := _points[index - 1]
			var to := _points[index]
			if from.x == to.x or from.y == to.y:
				var run := Rect2(from, Vector2.ZERO).expand(to)
				found.append(Rect2(run.position - half * (Vector2.ONE - side), run.size + 2.0 * half * (Vector2.ONE - side)))
				continue
			var steps := int(absf((to - from).dot(side)) / _STEP)
			for step in steps + 1:
				var along := float(step) / steps
				var at := from.lerp(to, along) * side + from.lerp(to, smoothstep(0.0, 1.0, along)) * (Vector2.ONE - side)
				found.append(Rect2(at - half, half * 2.0))
		return found

var _place: StringName
var _meets: Vector2
var _ways: Array[Way]
## What `ground()` answers.
var _ground: Array[Rect2] = []

## The paths whose round place is `place` (of `PLACES`, empty for a park with none) around `meets`, with the ways `ways`.
func _init(place := &"", meets := Vector2.INF, ways: Array[Way] = []) -> void:
	_place = place
	_meets = meets
	_ways = ways
	if _place != &"":
		_ground = _covered()

## The name of the round place in `PLACES`, empty where the park has no paths.
func place() -> StringName:
	return _place

## The middle of the round place.
func meets() -> Vector2:
	return _meets

## Every way out of the round place.
func runs() -> Array[Way]:
	return _ways

## The sides of the round place a way leaves by.
func openings() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for way in _ways:
		found.append(way.toward())
	return found

## The ground all of the gravel lies on: the round place in bands, where it widens into each way, and the ways.
func ground() -> Array[Rect2]:
	return _ground

func _covered() -> Array[Rect2]:
	var found: Array[Rect2] = []
	var half: Vector2 = PLACES[_place]
	var deep := _STEP * 0.5
	for band in ceili(2.0 * half.y / deep):
		var low := -half.y + deep * band
		var high := minf(low + deep, half.y)
		var nearest := clampf(0.0, low, high)
		var wide := half.x * sqrt(1.0 - (nearest / half.y) ** 2)
		found.append(Rect2(_meets + Vector2(-wide, low), Vector2(2.0 * wide, high - low)))
	for way in _ways:
		var side := Vector2(way.toward())
		var rim := _meets + half * side
		found.append(Rect2(rim, Vector2.ZERO).expand(rim + side * WIDENS).grow_individual(WIDE * absf(side.y), WIDE * absf(side.x),
				WIDE * absf(side.y), WIDE * absf(side.x)))
		found.append_array(way.ground())
	return found
