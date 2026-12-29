class_name ShutGround
extends RefCounted
## **The ground a planned body keeps her off**, as the day's rules read it: how far a point is from it. A plan answers its
## own (`EventPlan.shut_ground()`), and every rule that reads a body asks this value, so none keeps a reading of its own.
##
## **A parked vehicle's is the rectangle it is solid on** (`BodyStance`), which is several times as long as it is wide;
## every other body's is one disc, or several where a body takes its length from its road
## (`EventScheduler.ground_of()`).
##
## Never changes once made. No node and no map.

var _discs: Array[Vector3] = []
var _rects: Array[Rect2] = []

func _init(discs: Array[Vector3], rects: Array[Rect2]) -> void:
	_discs = discs
	_rects = rects

## Ground that keeps her off nothing.
static func nothing() -> ShutGround:
	return ShutGround.new([], [])

## One disc of `radius` round `at`; nothing for a radius of 0.
static func disc(at: Vector2, radius: float) -> ShutGround:
	return ShutGround.new([Vector3(at.x, at.y, radius)], []) if radius > 0.0 else nothing()

## Several, each `Vector3(x, y, radius)`.
static func discs(all: Array[Vector3]) -> ShutGround:
	return ShutGround.new(all, [])

static func rect(ground: Rect2) -> ShutGround:
	return ShutGround.new([], [ground])

func is_empty() -> bool:
	return _discs.is_empty() and _rects.is_empty()

## The discs it is made of, each `Vector3(x, y, radius)`: what a siting reads off the region's wall and doors, which are
## no parked vehicles.
func as_discs() -> Array[Vector3]:
	return _discs

## **Whether `point` is at most `reach` from it**: on it for a reach of 0, and where she cannot stand for her own radius.
func is_within(point: Vector2, reach: float) -> bool:
	for one in _discs:
		if point.distance_to(Vector2(one.x, one.y)) <= one.z + reach:
			return true
	for ground in _rects:
		if point.distance_to(point.clamp(ground.position, ground.end)) <= reach:
			return true
	return false

## **Whether any of it lies on `other`**: false where the two only touch.
func overlaps(other: ShutGround) -> bool:
	for ground in _rects:
		if other._reaches_into(ground):
			return true
	for ground in other._rects:
		if _reaches_into(ground):
			return true
	for one in _discs:
		for theirs in other._discs:
			if Vector2(one.x, one.y).distance_to(Vector2(theirs.x, theirs.y)) < one.z + theirs.z:
				return true
	return false

func _reaches_into(ground: Rect2) -> bool:
	for mine in _rects:
		if mine.intersects(ground):
			return true
	for one in _discs:
		var middle := Vector2(one.x, one.y)
		if middle.distance_to(middle.clamp(ground.position, ground.end)) < one.z:
			return true
	return false

## **The widest stretch of `strip`, read along `axis`, that none of it lies on**, in px: how wide a way is left to somebody who
## comes through the strip across that axis. The whole of it where nothing lies there.
func widest_way_through(strip: Rect2, axis: Vector2) -> float:
	var taken: Array[Vector2] = []
	for ground in _rects:
		if ground.intersects(strip):
			taken.append(Vector2(axis.dot(ground.position), axis.dot(ground.end)))
	for one in _discs:
		if ShutGround.discs([one])._reaches_into(strip):
			var middle := axis.dot(Vector2(one.x, one.y))
			taken.append(Vector2(middle - one.z, middle + one.z))
	taken.sort()
	var free_from := axis.dot(strip.position)
	var widest := 0.0
	for stretch in taken:
		widest = maxf(widest, stretch.x - free_from)
		free_from = maxf(free_from, stretch.y)
	return maxf(widest, axis.dot(strip.end) - free_from)

## The box round everything within `reach` of it; no area where there is none.
func box(reach := 0.0) -> Rect2:
	var all: Array[Rect2] = _rects.duplicate()
	for one in _discs:
		all.append(Rect2(one.x, one.y, 0.0, 0.0).grow(one.z))
	if all.is_empty():
		return Rect2()
	var round_it := all[0]
	for ground in all:
		round_it = round_it.merge(ground)
	return round_it.grow(reach)

## Every tile of `grid` whose middle is within `reach` of it, by row and then by column.
func tiles_within(grid: TileGrid, reach := 0.0) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if is_empty():
		return found
	var round_it := box(reach)
	var from := grid.tile_at(round_it.position)
	var to := grid.tile_at(round_it.end)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var tile := Vector2i(x, y)
			if is_within(grid.middle_of(tile), reach):
				found.append(tile)
	return found

## The same ground `by` further on.
func moved(by: Vector2) -> ShutGround:
	if by == Vector2.ZERO:
		return self
	var discs_there: Array[Vector3] = []
	for one in _discs:
		discs_there.append(one + Vector3(by.x, by.y, 0.0))
	var rects_there: Array[Rect2] = []
	for ground in _rects:
		rects_there.append(Rect2(ground.position + by, ground.size))
	return ShutGround.new(discs_there, rects_there)
