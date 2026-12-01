class_name ReachabilityFlood
extends RefCounted
## **One flood of a `ReachabilityGrid` taken a few keys at a time**, so a caller that has the time
## before the answer is asked for spends it a step at a frame and not in the call that wants the
## answer. `ReachabilityGrid.flood()` is this flood taken whole (`finish()`), so there is one
## implementation of the walk and "whole" is a way of running it: a flood stepped to its end holds
## exactly the keys a whole one holds, over the same `blocked` tiles.
##
## **It floods the `blocked` dictionary it was handed, not a copy of it**: the caller that goes on
## shutting ground in that dictionary drops the flood before it does, since the keys it has reached
## and the dirty cells it works over are those of the ground as it stood when the flood began.
## Model: no node.

## How many keys a step takes up: a fraction of a millisecond on the day's ground, so a caller that
## asks "is the time spent" between steps overruns its budget by little.
const KEYS_A_STEP := 128

var _grid: ReachabilityGrid
var _blocked: Dictionary
var _dirty: Dictionary
var _reached := {}
var _queue: Array[int] = []
var _head := 0

## `seeds` are the query keys the flood starts from (`ReachabilityGrid.begin_flood()` finds them),
## `dirty` the cells `blocked` touches.
func _init(grid: ReachabilityGrid, blocked: Dictionary, dirty: Dictionary, seeds: Array[int]) -> void:
	_grid = grid
	_blocked = blocked
	_dirty = dirty
	for key in seeds:
		if not _reached.has(key):
			_reached[key] = true
			_queue.append(key)

## Takes up at most `KEYS_A_STEP` keys and reaches what lies beside them. Nothing on a flood that
## is done.
func advance() -> void:
	var taken := 0
	while _head < _queue.size() and taken < KEYS_A_STEP:
		var key: int = _queue[_head]
		_head += 1
		taken += 1
		for neighbour in _grid.neighbour_keys(key, _blocked, _dirty):
			if not _reached.has(neighbour):
				_reached[neighbour] = true
				_queue.append(neighbour)

## Whether every key reached has been taken up.
func is_done() -> bool:
	return _head >= _queue.size()

## Takes every step that is left.
func finish() -> void:
	while not is_done():
		advance()

## The set of query keys reached, as `ReachabilityGrid.flood()` answers it, to hand to
## `ReachabilityGrid.reaches()` with the same `blocked`. Only of a flood that is done.
func reached() -> Dictionary:
	assert(is_done(), "ReachabilityFlood.reached() is asked of a flood that is not done")
	return _grid.sealed(_reached, _dirty)
