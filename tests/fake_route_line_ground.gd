class_name FakeRouteLineGround
extends RouteLineGround
## A stand-in for the free ground round the route boxes whose answers a check sets: how many route
## pieces a candidate touches, and which of them refuse her line or the ways across. It records the
## pieces it was asked about, in order, so a check of a rule's ask reads what the rule asked of the ground
## without a map or a corridor. A helper, not a suite: the runner loads only `test_*.gd`.

var _touched := PackedInt32Array()
var _line_refused: Array[int] = []
var _ways_refused: Array[int] = []
var _asked: Array[int] = []
var _has_routes := true

func _init() -> void:
	super(null, null)

## Sets the pieces every candidate touches.
func touching(pieces: Array[int]) -> FakeRouteLineGround:
	_touched = PackedInt32Array(pieces)
	return self

## Sets the pieces whose line a candidate does not keep.
func refusing_the_line_at(pieces: Array[int]) -> FakeRouteLineGround:
	_line_refused = pieces
	return self

## Sets the pieces whose ways across a candidate does not keep.
func refusing_the_ways_at(pieces: Array[int]) -> FakeRouteLineGround:
	_ways_refused = pieces
	return self

## Makes this a ground with no corridor to follow.
func without_routes() -> FakeRouteLineGround:
	_has_routes = false
	return self

## The pieces the rules asked about, in the order they asked.
func asked_pieces() -> Array[int]:
	return _asked

## Overrides RouteLineGround.has_routes.
func has_routes() -> bool:
	return _has_routes

## Overrides RouteLineGround.pieces_touched_by.
func pieces_touched_by(_candidate: EventPlan) -> PackedInt32Array:
	return _touched

## Overrides RouteLineGround.keeps_her_line.
func keeps_her_line(index: int, _candidate: EventPlan, _around: Array[EventPlan]) -> bool:
	_asked.append(index)
	return not _line_refused.has(index)

## Overrides RouteLineGround.keeps_the_ways_across.
func keeps_the_ways_across(index: int, _candidate: EventPlan, _around: Array[EventPlan]) -> bool:
	_asked.append(index)
	return not _ways_refused.has(index)
