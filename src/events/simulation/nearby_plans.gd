class_name NearbyPlans
extends RefCounted
## **The placed plans a run of questions about routes has to ask of**, where the questions are all
## about one stretch of ground (`EventDirector._begin_a_sweep()`): the day's plans, each held with the
## box round everything it measures a distance from (`EventPlan.bounds()`) and how near a route may
## come to it before it matters (`reach_of()`), and the few of them within reach of the stretch the
## routes asked so far lie in. A route far from every one of them is clear of the whole day's plans
## without asking one, and a route near some is asked of those alone.
##
## **Exact, not an estimate**: a plan is left out of the few only where it is at least its reach from
## the whole of a box round the stretch, which no route inside the box comes nearer than, so
## `near()` holds every plan a route could be within its reach of. A route outside the box widens it
## and the few are chosen again. The plans are as they stand when it is made: nothing it is asked of
## spends, places or moves one.

## How far round the routes asked of it the box the few are chosen for reaches, in px: a few streets,
## so that a run of questions about one walk's legs rarely leaves it.
const ROOM := 1000.0
## Slack on every comparison against a reach, in px, so a rounding of a distance the plan itself
## works out never leaves a plan out that it would have counted.
const SLACK := 0.5

var _spacing: float
var _plans: Array[EventPlan] = []
## Per plan of `_plans`, five numbers: its box's left, top, right and bottom, and its reach.
var _boxes := PackedFloat64Array()
## The box of the routes asked so far, and the box round it the few were chosen for.
var _seen := Rect2(Vector2.ZERO, Vector2(-1.0, -1.0))
var _room := Rect2(Vector2.ONE * 1.0e12, Vector2.ZERO)
var _near: Array[EventPlan] = []
var _near_boxes := PackedFloat64Array()

## Made over `plans` (placed and unspent), each of which matters to a route within `spacing` of it
## or within its own field's reach (`EventPlan.field_reach()`), whichever is more.
func _init(plans: Array[EventPlan], spacing: float) -> void:
	_spacing = spacing
	_plans = plans
	for plan in plans:
		var box := plan.bounds()
		_boxes.append_array(PackedFloat64Array([box.position.x, box.position.y, box.end.x,
				box.end.y, maxf(spacing, plan.field_reach()) + SLACK]))

## The plans `path` could be within reach of: every plan it is, and some it is not.
func near(path: PackedVector2Array) -> Array[EventPlan]:
	var low := path[0]
	var high := path[0]
	for point in path:
		low = Vector2(minf(low.x, point.x), minf(low.y, point.y))
		high = Vector2(maxf(high.x, point.x), maxf(high.y, point.y))
	if not _room.encloses(Rect2(low, high - low)):
		_widen_to(Rect2(low, high - low))
	var asked: Array[EventPlan] = []
	for i in _near.size():
		var at := i * 5
		if _gap_squared(_near_boxes, at, low, high) < _near_boxes[at + 4] * _near_boxes[at + 4]:
			asked.append(_near[i])
	return asked

## Chooses the few again for a box round `ROOM` more than the routes asked so far and `box`.
func _widen_to(box: Rect2) -> void:
	_seen = box if _seen.size.x < 0.0 else _seen.merge(box)
	_room = _seen.grow(ROOM)
	_near = []
	_near_boxes = PackedFloat64Array()
	for i in _plans.size():
		var at := i * 5
		if _gap_squared(_boxes, at, _room.position, _room.end) < _boxes[at + 4] * _boxes[at + 4]:
			_near.append(_plans[i])
			_near_boxes.append_array(_boxes.slice(at, at + 5))

## The square of the gap between the box held at `at` of `boxes` and the box from `low` to `high`, 0
## where they overlap.
static func _gap_squared(boxes: PackedFloat64Array, at: int, low: Vector2, high: Vector2) -> float:
	var across := maxf(maxf(boxes[at] - high.x, low.x - boxes[at + 2]), 0.0)
	var down := maxf(maxf(boxes[at + 1] - high.y, low.y - boxes[at + 3]), 0.0)
	return across * across + down * down
