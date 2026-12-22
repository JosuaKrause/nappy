class_name ParkPaths
extends RefCounted
## **Where the paths of one park lie**: in from the middle of each side of its lawn to a round place where they meet, off
## everything that stands there. A path bends round what is in its way, twice or four times at the most, and may end at the
## sand of the playground, whose far side the path of that side of the park then starts from.
##
## It is handed the lawn, its sand and the ground its things take, which `of_park()` reads off a map. It works the ways out once, when it is
## made, and moves nothing: paths are a drawing, and she walks on the grass as on the gravel. **A lawn with no room for the
## smallest round place and two ways out of it has no paths.**
##
## Ways run along the screen's axes on a grid of `_CELL` px round the lawn's middle. A way is found by its bends: first
## straight, then with two, then with four, and among those with as many the one that comes out nearest the middle of its side.

## Half a path's width, and a hair more than half its depth.
const HALF := 21.0
## How far from the point where a path turns its picture reaches along each arm.
const BEND := 24.0
## Half of each round place each way, by its name, the largest first.
const PLACES := {&"large": Vector2(84.0, 60.0), &"middle": Vector2(64.0, 46.0), &"small": Vector2(46.0, 32.0)}
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

const _CELL := 8.0
## The grass left between a path or the round place and the sand, the lawn's edge and another path.
const _GRASS := 8.0
const _FROM_THE_EDGE := 20.0
const _BETWEEN_PATHS := 24.0
## The least run of a path between two bends, before its first one and after its last one before the sand, in cells.
const _RUN := 6
const _FIRST_RUN := 3
const _LAST_RUN := 4
## How far a path goes aside in one go, and how far from the lawn's middle the round place may be, in cells.
const _ASIDE := 20
const _FAR := 20
## How many places of a size are tried, and how far apart, in cells; and how many of the smallest, closer together, on a lawn
## where none of those has two ways out.
const _TRIED := 6
const _APART := 4
const _TRIED_LAST := 40
const _APART_LAST := 2
const _MOST_BENDS := 4
## The grass between a trunk and a path. A trunk that is drawn over a path stands in it to the eye, wherever its foot is, so
## the whole of what shows of it is kept clear; its crown may hang over a path.
const _ROUND_A_TRUNK := 2.0
## How much of a crown over its trunk a path that starts at the sand keeps out from under.
const _CROWN := 30.0
## What a cell of the grid holds: something a path keeps off, or the sand it may end at.
const _SHUT := 1
const _SAND := 2

## One way: the points it runs through, from where it begins to where it ends, one at each bend.
class Way extends RefCounted:
	var _points: PackedVector2Array
	var _from_sand: bool
	var _to_sand: bool

	func _init(through: PackedVector2Array, from_sand: bool, to_sand: bool) -> void:
		_points = through
		_from_sand = from_sand
		_to_sand = to_sand

	func points() -> PackedVector2Array:
		return _points

	## Whether it begins at the sand rather than in the round place.
	func begins_at_the_sand() -> bool:
		return _from_sand

	## Whether it ends at the sand rather than at the lawn's edge.
	func ends_at_the_sand() -> bool:
		return _to_sand

var _lawn: Rect2
var _sand: Rect2
var _things: Array[Rect2]
## The grid: the place of its first cell, how many cells it has each way, and what each holds.
var _first: Vector2
var _cells: Vector2i
var _held := PackedByteArray()

var _place := &""
var _meets := Vector2.INF
var _openings: Array[Vector2i] = []
var _ways: Array[Way] = []

## The paths of `lawn`, whose sand is `sand` (empty where it has none), off the ground of `things`.
func _init(lawn: Rect2, sand: Rect2, things: Array[Rect2]) -> void:
	_lawn = lawn
	_sand = sand
	_things = things
	_lay_the_grid()
	_find()

## The name of the round place in `PLACES`, empty where the lawn has no paths.
func place() -> StringName:
	return _place

## The middle of the round place.
func meets() -> Vector2:
	return _meets

## The sides of the round place a way leaves by.
func openings() -> Array[Vector2i]:
	return _openings

## Every way, the one to the sand first where there is one.
func runs() -> Array[Way]:
	return _ways

## The paths of the park of the lot anchored at block `anchor` of `map`, which has open ground: off the trunks of its trees and
## the benches of its people, as they stand on a day that keeps no ground of the park for anything else.
static func of_park(map: CityMap, anchor: Vector2i) -> ParkPaths:
	var layout := map.layout_of(anchor)
	var trees := ParkTrees.planted(map, anchor, GameEnums.BlockPurpose.PARK)
	var things: Array[Rect2] = []
	for tree in trees:
		things.append(Sprites.standing_rect(tree.at(), TreePictures.trunk_size(tree.variant(), tree.scale())).grow(_ROUND_A_TRUNK))
	for somebody in ParkPeople.placed(map, anchor, layout, ParkPeople.pictures_round(map, layout, trees)):
		if somebody.pose() == ParkPeople.Pose.SITTING:
			things.append(Sprites.standing_rect(somebody.at(), ParkPeople.ROOM_FOR[ParkPeople.Pose.SITTING] as Vector2))
	return ParkPaths.new(map.tile_rect_to_world(layout.open_ground()),
			map.tile_rect_to_world(layout.playground_rect()) if layout.has_playground() else Rect2(), things)

# --------------------------------------------------------------------------------- the grid ---

func _lay_the_grid() -> void:
	var middle := _lawn.get_center().floor()
	var half := ((_lawn.size * 0.5).floor() / _CELL).floor()
	_first = middle - half * _CELL
	_cells = Vector2i(half) * 2 + Vector2i.ONE
	_held.resize(_cells.x * _cells.y)
	if _sand.has_area():
		_hold(_sand.grow(HALF), _SAND)
	for thing in _things:
		_hold(thing.grow(HALF), _SHUT)

func _hold(ground: Rect2, what: int) -> void:
	var low := Vector2i(((ground.position - _first) / _CELL).ceil()).maxi(0)
	var high := Vector2i(((ground.end - _first) / _CELL).floor()).min(_cells - Vector2i.ONE)
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			_held[y * _cells.x + x] = what

func _at(cell: Vector2i) -> Vector2:
	return _first + Vector2(cell) * _CELL

# --------------------------------------------------------------------------------- the search ---

## Tries the places a round place fits, the largest and the nearest to the middle first, and keeps the one the most sides
## are joined to; the first that joins all four is taken.
func _find() -> void:
	var bare := _held.duplicate()
	var most := 1
	var tried: Array[StringName] = []
	tried.assign(PLACES.keys())
	tried.append(tried[-1])
	for turn in tried.size():
		var named := tried[turn]
		var last := turn == tried.size() - 1
		if last and most > 1:
			return
		for cell in _fitting(PLACES[named] as Vector2, _TRIED_LAST if last else _TRIED, _APART_LAST if last else _APART):
			_held = bare.duplicate()
			var openings: Array[Vector2i] = []
			var ways := _ways_from(cell, PLACES[named] as Vector2, openings)
			var joined := ways.filter(func(way: Way) -> bool: return not way.ends_at_the_sand()).size()
			if joined > most and openings.size() > 1:
				most = joined
				_place = named
				_meets = _at(cell)
				_openings = openings
				_ways = ways
			if most == SIDES.size() or last and most > 1:
				return

## Up to `most` cells, `apart` from each other, where a round place of `half` lies off everything, the nearest to the lawn's
## middle first.
func _fitting(half: Vector2, most: int, apart: int) -> Array[Vector2i]:
	var room := Rect2(_lawn.position + half, _lawn.size - half * 2.0).grow(-_FROM_THE_EDGE)
	var found: Array[Vector2i] = []
	if room.size.x < 0.0 or room.size.y < 0.0:
		return found
	var middle := (_cells - Vector2i.ONE) / 2
	var taken := {}
	for thing in _things:
		var low := Vector2i(((thing.position - half - _first) / _CELL).ceil())
		var high := Vector2i(((thing.end + half - _first) / _CELL).floor())
		for y in range(maxi(low.y, middle.y - _FAR), mini(high.y, middle.y + _FAR) + 1):
			for x in range(maxi(low.x, middle.x - _FAR), mini(high.x, middle.x + _FAR) + 1):
				var at := _first + Vector2(x, y) * _CELL
				if ((at.clamp(thing.position, thing.end) - at) / half).length_squared() < 1.0:
					taken[Vector2i(x, y)] = true
	var fits: Array[Vector2i] = []
	for y in range(maxi(middle.y - _FAR, 0), mini(middle.y + _FAR, _cells.y - 1) + 1):
		for x in range(maxi(middle.x - _FAR, 0), mini(middle.x + _FAR, _cells.x - 1) + 1):
			var cell := Vector2i(x, y)
			var at := _at(cell)
			if taken.has(cell) or at != at.clamp(room.position, room.end):
				continue
			if not (_sand.has_area() and Rect2(at - half, half * 2.0).grow(_GRASS - 1.0).intersects(_sand)):
				fits.append(cell)
	fits.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var far := (a - middle).length_squared() - (b - middle).length_squared()
		return far < 0 if far != 0 else a < b)
	for cell in fits:
		if found.all(func(other: Vector2i) -> bool: return maxi(absi(cell.x - other.x), absi(cell.y - other.y)) >= apart):
			found.append(cell)
			if found.size() == most:
				break
	return found

## The ways from the round place at `cell`: to the sand, if the lawn has any, then to each side of the lawn, from the
## place or else from the sand's own side. The sides of the place they leave by go into `openings`.
func _ways_from(cell: Vector2i, half: Vector2, openings: Array[Vector2i]) -> Array[Way]:
	var ways: Array[Way] = []
	var at := _at(cell)
	if _sand.has_area():
		for side in SIDES:
			var gap := (_sand.position - at).dot(side) if side.x + side.y > 0 else (_sand.end - at).dot(side)
			if openings.is_empty() and gap > absf(half.dot(side)):
				_add(ways, openings, side, half, _way(cell, side, half, true, false))
	for side in SIDES:
		if side in openings:
			continue
		_add(ways, openings, side, half, _way(cell, side, half, false, false))
	if _sand.has_area():
		_hold(Rect2(at - half, half * 2.0).grow(_BETWEEN_PATHS), _SHUT)
		# Between the sand and the lawn's edge a path can be so short that one crown would cover it.
		for thing in _things:
			_hold(thing.grow(HALF).grow_side(SIDE_TOP, _CROWN), _SHUT)
		for side in SIDES:
			if _is_joined(ways, side):
				continue
			var from := Vector2i(((_sand.get_center() + _sand.size * 0.5 * Vector2(side) - _first) / _CELL).round())
			for aside: int in [0, -_FIRST_RUN, _FIRST_RUN]:
				var way := _way(from + Vector2i(side.y, side.x) * aside, side, Vector2.ZERO, false, true)
				if way != null:
					_add(ways, [], side, Vector2.ZERO, way)
					break
	return ways

func _add(ways: Array[Way], openings: Array[Vector2i], side: Vector2i, half: Vector2, way: Way) -> void:
	if way == null:
		return
	ways.append(way)
	openings.append(side)
	var points := way.points()
	# From the rim on: what is inside the round place is in no other way's way.
	points[0] += half * Vector2(side)
	for index in range(1, points.size()):
		_hold(Rect2(points[index - 1], Vector2.ZERO).expand(points[index]).grow(HALF + _BETWEEN_PATHS), _SHUT)

## Whether one of `ways` comes out on `side` of the lawn.
func _is_joined(ways: Array[Way], side: Vector2i) -> bool:
	return ways.any(func(way: Way) -> bool:
		var points := way.points()
		return not way.ends_at_the_sand() and Vector2i((points[-1] - points[-2]).sign()) == side)

## The way out on `side` from the thing whose middle is `from` and whose half is `half`, to the lawn's edge or, where
## `to_sand`, to the sand; null where there is none with so few bends. **It never turns back**: it goes toward its side or
## aside, so it has an even number of bends and each cell is passed once each way.
func _way(from: Vector2i, side: Vector2i, half: Vector2, to_sand: bool, from_sand: bool) -> Way:
	var skipped := ceili(absf(half.dot(side)) / _CELL)
	var passed := [PackedByteArray(), PackedByteArray()]
	for way_round: PackedByteArray in passed:
		way_round.resize(_held.size())
	# Every bend found: its cell, and the bend before it.
	var bends: Array[Vector2i] = [from]
	var before := PackedInt32Array([-1])
	var turn_from := 0
	for bend in _MOST_BENDS + 1:
		var last := bends.size()
		var seen: PackedByteArray = passed[bend % 2]
		var best := -1
		var best_far := INF
		for index in range(turn_from, last):
			for step: Vector2i in ([side] if bend % 2 == 0 else [Vector2i(side.y, side.x), -Vector2i(side.y, side.x)]):
				var run := 0
				var cell := bends[index]
				while bend % 2 == 0 or run < _ASIDE:
					run += 1
					cell += step
					if cell.x < 0 or cell.y < 0 or cell.x >= _cells.x or cell.y >= _cells.y:
						if step == side and not to_sand and _off_middle(cell, side) < best_far:
							best = index
							best_far = _off_middle(cell, side)
						break
					var number := cell.y * _cells.x + cell.x
					# What it leaves is not in its way: the round place, or the sand it starts from.
					var past := bend > 0 or run > (ceili(HALF / _CELL) if from_sand else skipped) \
							or from_sand and _held[number] == _SHUT
					if past and _held[number] != 0:
						if step == side and to_sand and _held[number] == _SAND and run >= _LAST_RUN \
								and _meets_the_sand(cell, side) and _off_middle(cell, side) < best_far:
							best = index
							best_far = _off_middle(cell, side)
						break
					if seen[number] != 0:
						break
					seen[number] = 1
					if run >= (_RUN if bend > 0 else skipped + _FIRST_RUN) and _may_turn(cell):
						bends.append(cell)
						before.append(index)
		if best >= 0:
			return _through(bends, before, best, side, to_sand, from_sand)
		turn_from = last
	return null

## How far from the middle of the lawn's side `side` a way through `cell` comes out, in cells.
func _off_middle(cell: Vector2i, side: Vector2i) -> float:
	return absf(Vector2(cell - (_cells - Vector2i.ONE) / 2).dot(Vector2(side.y, side.x)))

## Whether a path running through `cell` to `side` comes to the sand with its whole width.
func _meets_the_sand(cell: Vector2i, side: Vector2i) -> bool:
	var at := _at(cell)
	return absf((at - _sand.get_center()).dot(Vector2(side.y, side.x))) <= absf(_sand.size.dot(Vector2(side.y, side.x))) * 0.5 - HALF

## Whether a path may turn at `cell`: so far in that it runs beside the lawn's edge with grass between.
func _may_turn(cell: Vector2i) -> bool:
	var at := _at(cell)
	var room := _lawn.grow(-HALF - _FROM_THE_EDGE)
	return at == at.clamp(room.position, room.end)

func _through(bends: Array[Vector2i], before: PackedInt32Array, last: int, side: Vector2i, to_sand: bool,
		from_sand: bool) -> Way:
	var points := PackedVector2Array()
	var index := last
	while index >= 0:
		points.append(_at(bends[index]))
		index = before[index]
	points.reverse()
	var goal := _sand if to_sand else _lawn
	points.append(_on_edge(points[-1], goal, -side if to_sand else side))
	if from_sand:
		points[0] = _on_edge(points[0], _sand, side)
	return Way.new(points, from_sand, to_sand)

## `at` moved onto the `side` of `ground`.
static func _on_edge(at: Vector2, ground: Rect2, side: Vector2i) -> Vector2:
	var edge := ground.end if side.x + side.y > 0 else ground.position
	return Vector2(edge.x, at.y) if side.x != 0 else Vector2(at.x, edge.y)
