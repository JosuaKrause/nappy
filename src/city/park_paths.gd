class_name ParkPaths
extends RefCounted
## **Where the paths of one park lie**: a round place near the middle of its lawn, ways out of it to the sides of the lawn that
## can be reached and to the sand of its playground, and a short way from the sand to a side the round place does not reach.
## All of it is off everything that stands there. Usually two of the four sides reach the round place itself.
##
## It is handed the lawn, its sand and the ground its things take, which `of_park()` reads off a map. It works the ways out
## once, when it is made, and moves nothing: paths are a drawing, and she walks on the grass as on the gravel. **A lawn with no
## room for the smallest round place and two ways out of it has no paths.**
##
## **A way is as straight as it can be.** It runs straight toward its side, and where something is in its way it swings aside in
## a long, soft curve (`CURVES`) and runs on; it never turns a corner. Of the ways to a side the one with the fewest curves is
## taken, among those the one that swings aside least and comes out nearest the middle of its side. Everything is laid on a grid
## of `_CELL` px round the lawn's middle.

## Half a path's width, and a hair more than half its depth.
const HALF := 21.0
## **The curves a path may take: how far aside each goes, by px, and over what length**, so none is steeper than two to three.
## Each has its pictures.
const CURVES := {24: 72, 56: 112, 104: 152}
## Half of each round place each way, by its name, the largest first.
const PLACES := {&"large": Vector2(84.0, 60.0), &"middle": Vector2(64.0, 46.0), &"small": Vector2(46.0, 32.0)}
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

const _CELL := 8.0
## The grass left between a path or the round place and the sand, the lawn's edge and another path.
const _GRASS := 8.0
const _FROM_THE_EDGE := 20.0
const _BETWEEN_PATHS := 24.0
## The least straight run of a path in cells: before its first curve, between two, and before the sand.
const _FIRST_RUN := 1
const _RUN := 2
const _LAST_RUN := 4
## How far from the lawn's middle the round place may be, in cells; on a big lawn half the way to its side.
const _FAR := 20
## How many places of a size are tried, and how far apart at the least, in cells, farther on a big lawn; and how many of the
## smallest, closer together, on a lawn where none of those has two ways out.
const _TRIED := 6
const _APART := 4
const _TRIED_LAST := 150
const _APART_LAST := 1
const _MOST_CURVES := 3
## What a side joined and a side the round place itself reaches count beside one curve, when two round places are compared.
const _WORTH := 4
## What is good enough for no smaller round place to be tried: three sides that it reaches, with two curves.
const _ENOUGH := 6 * _WORTH - 2
## The grass between a trunk and a path. A trunk that is drawn over a path stands in it to the eye, wherever its foot is, so
## the whole of what shows of it is kept clear; its crown may hang over a path.
const _ROUND_A_TRUNK := 2.0
## How much of a crown over its trunk a path that starts at the sand keeps out from under.
const _CROWN := 30.0
## What a cell of the grid holds: something a path keeps off, or the sand it may end at.
const _SHUT := 1
const _SAND := 2

## One way: the points it runs through, from where it begins to where it ends. Between two points that lie straight before each
## other it is straight, and between any other two it is a curve of `CURVES`. Its first and its last length are straight.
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

	## The side of the lawn it runs toward.
	func toward() -> Vector2i:
		return Vector2i((_points[-1] - _points[-2]).sign())

	## How many curves it has.
	func curves() -> int:
		var found := 0
		for index in range(1, _points.size()):
			found += int(_points[index - 1].x != _points[index].x and _points[index - 1].y != _points[index].y)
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
			var steps := int(absf((to - from).dot(side)) / _CELL)
			for step in steps + 1:
				var along := float(step) / steps
				var at := from.lerp(to, along) * side + from.lerp(to, smoothstep(0.0, 1.0, along)) * (Vector2.ONE - side)
				found.append(Rect2(at - half, half * 2.0))
		return found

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
## The cells each of `CURVES` passes (`_passed_by()`).
var _passed: Dictionary = {}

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

## The ground all of its gravel lies on, the round place in bands.
func ground() -> Array[Rect2]:
	var found: Array[Rect2] = []
	if _place == &"":
		return found
	var half: Vector2 = PLACES[_place]
	var deep := _CELL * 0.5
	for band in ceili(2.0 * half.y / deep):
		var low := -half.y + deep * band
		var high := minf(low + deep, half.y)
		var nearest := clampf(0.0, low, high)
		var wide := half.x * sqrt(1.0 - (nearest / half.y) ** 2)
		found.append(Rect2(_meets + Vector2(-wide, low), Vector2(2.0 * wide, high - low)))
	for way in _ways:
		found.append_array(way.ground())
	return found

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
			things.append(ParkPeople.bench_at(somebody.at()))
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

## Tries the places a round place of each size fits, the largest and the nearest to the middle first, and keeps the best: a
## side joined counts, a side reached from the round place itself counts again, and a curve counts a little against it. A
## smaller place is taken where more sides reach it.
func _find() -> void:
	var bare := _held.duplicate()
	var best := 0
	var tried: Array[StringName] = []
	tried.assign(PLACES.keys())
	tried.append(tried[-1])
	for turn in tried.size():
		var named := tried[turn]
		var last := turn == tried.size() - 1
		if last and best > 0:
			return
		for cell in _fitting(PLACES[named] as Vector2, _TRIED_LAST if last else _TRIED, _APART_LAST if last else maxi(_APART, _cells.x / 14)):
			_held = bare.duplicate()
			var openings: Array[Vector2i] = []
			var ways := _ways_from(cell, PLACES[named] as Vector2, openings)
			var worth := _worth_of(ways)
			if worth > best and openings.size() > 1:
				best = worth
				_place = named
				_meets = _at(cell)
				_openings = openings
				_ways = ways
			if best == 2 * _WORTH * SIDES.size() or last and best > 0:
				return
		if best >= _ENOUGH:
			return

## What the paths `ways` are worth beside others of the same lawn.
static func _worth_of(ways: Array[Way]) -> int:
	var worth := 0
	for way in ways:
		if not way.ends_at_the_sand():
			worth += _WORTH if way.begins_at_the_sand() else 2 * _WORTH
		worth -= way.curves()
	return maxi(worth, 1) if not ways.is_empty() else 0

## Up to `most` cells, `apart` from each other, where a round place of `half` lies off everything, the nearest to the lawn's
## middle first.
func _fitting(half: Vector2, most: int, apart: int) -> Array[Vector2i]:
	var room := Rect2(_lawn.position + half, _lawn.size - half * 2.0).grow(-_FROM_THE_EDGE)
	var found: Array[Vector2i] = []
	if room.size.x < 0.0 or room.size.y < 0.0:
		return found
	var middle := (_cells - Vector2i.ONE) / 2
	var far := (middle / 2).maxi(_FAR)
	# The cells looked at, the last ones included.
	var reach := Rect2i((middle - far).maxi(0), Vector2i.ZERO).expand((middle + far).min(_cells - Vector2i.ONE))
	var taken := PackedByteArray()
	taken.resize(_held.size())
	for thing in _things:
		var low := Vector2i(((thing.position - half - _first) / _CELL).ceil())
		var high := Vector2i(((thing.end + half - _first) / _CELL).floor())
		for y in range(maxi(low.y, reach.position.y), mini(high.y, reach.end.y) + 1):
			for x in range(maxi(low.x, reach.position.x), mini(high.x, reach.end.x) + 1):
				var at := _first + Vector2(x, y) * _CELL
				if ((at.clamp(thing.position, thing.end) - at) / half).length_squared() < 1.0:
					taken[y * _cells.x + x] = 1
	# How far from the middle, squared, and then the cell, in one number, so that they sort by it.
	var fits := PackedInt64Array()
	for y in range(reach.position.y, reach.end.y + 1):
		for x in range(reach.position.x, reach.end.x + 1):
			if taken[y * _cells.x + x] != 0:
				continue
			var at := _first + Vector2(x, y) * _CELL
			if at == at.clamp(room.position, room.end) \
					and not (_sand.has_area() and Rect2(at - half, half * 2.0).grow(_GRASS - 1.0).intersects(_sand)):
				var away := (x - middle.x) * (x - middle.x) + (y - middle.y) * (y - middle.y)
				fits.append((away * _cells.x + x) * _cells.y + y)
	fits.sort()
	for fit in fits:
		var cell := Vector2i(int(fit / _cells.y) % _cells.x, fit % _cells.y)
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
	# From the rim on: what is inside the round place is in no other way's way.
	var points := way.points()
	points[0] += half * Vector2(side)
	for ground in Way.new(points, false, false).ground():
		_hold(ground.grow(1.0 + _BETWEEN_PATHS), _SHUT)

## Whether one of `ways` comes out on `side` of the lawn.
func _is_joined(ways: Array[Way], side: Vector2i) -> bool:
	return ways.any(func(way: Way) -> bool: return not way.ends_at_the_sand() and way.toward() == side)

## The way out on `side` from the thing whose middle is `from` and whose half is `half`, to the lawn's edge or, where
## `to_sand`, to the sand; null where there is none with so few curves. **It never turns back**: every length of it goes on
## toward its side, so a cell passed once needs no second visit, and the first round that comes out has the fewest curves.
func _way(from: Vector2i, side: Vector2i, half: Vector2, to_sand: bool, from_sand: bool) -> Way:
	var skipped := ceili(absf(half.dot(side)) / _CELL)
	var left := Vector2i(side.y, side.x)
	var seen := PackedByteArray()
	seen.resize(_held.size())
	# Every point found where a straight length begins or ends: its cell, the point before it, and how far aside it is by then.
	var cells: Array[Vector2i] = [from]
	var before := PackedInt32Array([-1])
	var aside := PackedInt32Array([0])
	var starts: Array[int] = [0]
	# How far aside the best curve so far is that comes out at a cell, 0 where none does.
	var landed := PackedInt32Array()
	landed.resize(_held.size())
	for curve in _MOST_CURVES + 1:
		var next: Array[int] = []
		var turns: Array[Vector3i] = []
		var best := -1
		var least := INF
		for start in starts:
			var cell := cells[start]
			var run := 0
			while true:
				run += 1
				cell += side
				var out := cell.x < 0 or cell.y < 0 or cell.x >= _cells.x or cell.y >= _cells.y
				var number := cell.y * _cells.x + cell.x
				# What it leaves is not in its way: the round place, or the sand it starts from.
				var past := curve > 0 or run > (ceili(HALF / _CELL) if from_sand else skipped) \
						or from_sand and not out and _held[number] == _SHUT
				if out or past and _held[number] != 0:
					var arrived := not to_sand if out else to_sand and _held[number] == _SAND and run >= _LAST_RUN \
							and _meets_the_sand(cell, side)
					var cost := aside[start] + 0.5 * _off_middle(cell, side)
					if arrived and cost < least:
						best = start
						least = cost
					break
				if seen[number] != 0:
					break
				seen[number] = 1
				var straight := run - (skipped + _FIRST_RUN if curve == 0 else _RUN)
				if curve < _MOST_CURVES and straight >= 0:
					turns.append(Vector3i(cell.x, cell.y, start))
		if best >= 0:
			return _through(cells, before, best, side, to_sand, from_sand)
		# None came out straight from here, so a curve is tried at every place they passed.
		for turn in turns:
			var cell := Vector2i(turn.x, turn.y)
			if not _may_turn(cell):
				continue
			for far: int in CURVES:
				for hand: int in [-1, 1]:
					var end := _end_of(cell, side, left * hand, far)
					if end.x < 0:
						continue
					var number := end.y * _cells.x + end.x
					var gone := aside[turn.z] + int(far / _CELL)
					if seen[number] != 0 or landed[number] > 0 and landed[number] <= gone:
						continue
					landed[number] = gone
					cells.append(cell)
					before.append(turn.z)
					aside.append(aside[turn.z])
					cells.append(end)
					before.append(cells.size() - 2)
					aside.append(gone)
					next.append(cells.size() - 1)
		# The least far aside first, so that where two ways meet the straighter one goes on.
		next.sort_custom(func(a: int, b: int) -> bool: return aside[a] < aside[b] if aside[a] != aside[b] else a < b)
		starts = next
	return null

## Where a curve from `cell` toward `side` comes out that goes `far` px to `hand`, (-1, -1) where something is in its way.
func _end_of(cell: Vector2i, side: Vector2i, hand: Vector2i, far: int) -> Vector2i:
	var end := cell + side * int(CURVES[far] / _CELL) + hand * int(far / _CELL)
	if end.x < 0 or end.y < 0 or end.x >= _cells.x or end.y >= _cells.y or _held[end.y * _cells.x + end.x] != 0 \
			or not _may_turn(end):
		return -Vector2i.ONE
	for step in _passed_by(far):
		var at := cell + side * step.x + hand * step.y
		if _held[at.y * _cells.x + at.x] != 0:
			return -Vector2i.ONE
	return end

## The cells a curve that goes `far` px aside passes: how far on, and how far aside, both neighbors where it runs between two.
func _passed_by(far: int) -> Array[Vector2i]:
	if not _passed.has(far):
		var found: Array[Vector2i] = []
		var long := int(CURVES[far] / _CELL)
		for along in range(1, long + 1):
			var over := far / _CELL * smoothstep(0.0, 1.0, float(along) / long)
			found.append(Vector2i(along, floori(over)))
			if ceili(over) != floori(over):
				found.append(Vector2i(along, ceili(over)))
		_passed[far] = found
	return _passed[far]

## How far from the middle of the lawn's side `side` a way through `cell` comes out, in cells.
func _off_middle(cell: Vector2i, side: Vector2i) -> float:
	return absf(Vector2(cell - (_cells - Vector2i.ONE) / 2).dot(Vector2(side.y, side.x)))

## Whether a path running through `cell` to `side` comes to the sand with its whole width.
func _meets_the_sand(cell: Vector2i, side: Vector2i) -> bool:
	var at := _at(cell)
	return absf((at - _sand.get_center()).dot(Vector2(side.y, side.x))) <= absf(_sand.size.dot(Vector2(side.y, side.x))) * 0.5 - HALF

## Whether a curve may begin or end at `cell`: so far in that a path beside the lawn's edge has grass between, and one that
## comes to the edge comes straight.
func _may_turn(cell: Vector2i) -> bool:
	var at := _at(cell)
	var room := _lawn.grow(-HALF - _FROM_THE_EDGE)
	return at == at.clamp(room.position, room.end)

func _through(cells: Array[Vector2i], before: PackedInt32Array, last: int, side: Vector2i, to_sand: bool,
		from_sand: bool) -> Way:
	var points := PackedVector2Array()
	var index := last
	while index >= 0:
		points.append(_at(cells[index]))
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
