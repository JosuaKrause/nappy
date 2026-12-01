class_name WeightedField
extends RefCounted
## **The cheapest way to every tile from one tile, over a grid where stepping onto a tile costs what
## that tile says**: the sweep `RouteRigPlanner` plans a walk over. `CityMap.walk_field()`'s answer
## with a cost per step, in the same flat grid (`y * width + x`) and the same `CityMap.UNREACHED`
## and `CityMap.BLOCKED` values, so `CityMap.distance_at()` reads it unchanged — the smallest
## neighbour of any reached tile is a cheapest way back toward `from`, since no neighbour can be
## cheaper than the tile's own cost less the step onto it.
##
## **The sweep ends once `until` is settled**: every tile nearer than it is final by then, and the
## walk back from it only ever steps to a nearer tile, so what it reads is the whole sweep's, tie for
## tie. A bucket queue rather than a heap: every step costs at least 1 and less than `ring`, so a ring
## of buckets holds every distance still to be settled. The four neighbour steps are written out, as
## `walk_field()`'s are, for its reason.

var _width: int
var _height: int
var _walkable: PackedByteArray
var _steps: PackedInt32Array
var _ring: int

## A grid `width` by `height` tiles: `walkable` is 1 on a tile that is ground at all, `steps` what a
## step onto each costs, and `ring` is above the dearest step a sweep will ever meet (including
## what `sweep()` is given as `extra`).
func _init(width: int, height: int, walkable: PackedByteArray, steps: PackedInt32Array,
		ring: int) -> void:
	_width = width
	_height = height
	_walkable = walkable
	_steps = steps
	_ring = ring

## The field from `from`: `blocked`'s tiles are `BLOCKED`, `extra[tile]` is added to the cost of
## stepping onto `tile`, and the sweep ends once `until` is settled (a tile off the grid sweeps the
## whole of it). All a field of `UNREACHED` and `BLOCKED` where `from` is off the grid or not ground.
func sweep(from: Vector2i, blocked: Dictionary, extra: Dictionary,
		until: Vector2i) -> PackedInt32Array:
	var cells := _width * _height
	var field := PackedInt32Array()
	field.resize(cells)
	field.fill(CityMap.UNREACHED)
	for tile: Vector2i in blocked:
		if _on_the_grid(tile):
			field[tile.y * _width + tile.x] = CityMap.BLOCKED
	if not _on_the_grid(from) or _walkable[from.y * _width + from.x] == 0:
		return field
	var step := _steps.duplicate()
	for tile: Vector2i in extra:
		if _on_the_grid(tile):
			step[tile.y * _width + tile.x] += int(extra[tile])
	var buckets: Array[Array] = []
	for slot in _ring:
		buckets.append([])
	var start := from.y * _width + from.x
	field[start] = 0
	buckets[0].append(start)
	var pending := 1
	var distance := 0
	var target := until.y * _width + until.x if _on_the_grid(until) else -1
	while pending > 0:
		if target >= 0 and field[target] >= 0 and field[target] <= distance:
			break
		var slot := distance % _ring
		var bucket: Array = buckets[slot]
		buckets[slot] = []
		pending -= bucket.size()
		for index: int in bucket:
			if field[index] != distance:
				continue
			var x := index % _width
			if x > 0:
				pending += _relax(field, buckets, step, index - 1, distance)
			if x < _width - 1:
				pending += _relax(field, buckets, step, index + 1, distance)
			if index >= _width:
				pending += _relax(field, buckets, step, index - _width, distance)
			if index + _width < cells:
				pending += _relax(field, buckets, step, index + _width, distance)
		distance += 1
	return field

func _on_the_grid(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < _width and tile.y < _height

## One step of `sweep()` onto `to`: answers 1 when it queued `to` at a new cost, else 0.
func _relax(field: PackedInt32Array, buckets: Array[Array], step: PackedInt32Array, to: int,
		distance: int) -> int:
	if _walkable[to] == 0:
		return 0
	var known := field[to]
	if known == CityMap.BLOCKED:
		return 0
	var reach := distance + step[to]
	if known != CityMap.UNREACHED and reach >= known:
		return 0
	field[to] = reach
	buckets[reach % _ring].append(to)
	return 1
