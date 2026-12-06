class_name NearbyPlans
extends RefCounted
## **The placed plans a run of questions about routes has to ask of**, where the questions are all
## about one stretch of ground (`EventDirector._begin_a_sweep()`): the day's plans, each read for its
## box and how near a route may come to it before it matters (`PlanBoxes`), and the few of them
## within reach of the stretch the routes asked so far lie in. A route far from every one of them is clear of the whole day's plans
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

var _spacing: float
var _plans: Array[EventPlan] = []
## What says which plans are within reach of a box (`PlanBoxes.near()`), the one reading of a plan's box
## and reach.
var _boxes: PlanBoxes
## The box of the routes asked so far, and the box round it the few were chosen for.
var _seen := Rect2(Vector2.ZERO, Vector2(-1.0, -1.0))
var _room := Rect2(Vector2.ONE * 1.0e12, Vector2.ZERO)
var _near: Array[EventPlan] = []
## What `_boxes` read of each of `_plans`, once, at the first question (`_widen_to()`): a sweep whose
## routes are all refused before one is asked of the plans reads none. Nothing a sweep asks moves a
## plan, so the plans are as they stood when this was made.
var _every_row := PackedFloat64Array()
var _read := false
## What `_boxes` read of each of `_near`, once (`PlanBoxes.rows_of()`): a route asks it, and no plan.
var _rows := PackedFloat64Array()

## Made over `plans` (placed and unspent), each of which matters to a route within `spacing` of it
## or within its own field's reach (`EventPlan.field_reach()`), whichever is more. `boxes` reads the
## plans' boxes: handed in where a caller keeps one for the same plans, else made here.
func _init(plans: Array[EventPlan], spacing: float, boxes: PlanBoxes = null) -> void:
	_spacing = spacing
	_plans = plans
	_boxes = boxes if boxes else PlanBoxes.new()

## The plans `path` could be within reach of: every plan it is, and some it is not.
func near(path: PackedVector2Array) -> Array[EventPlan]:
	var low := path[0]
	var high := path[0]
	for point in path:
		low = Vector2(minf(low.x, point.x), minf(low.y, point.y))
		high = Vector2(maxf(high.x, point.x), maxf(high.y, point.y))
	if not _room.encloses(Rect2(low, high - low)):
		_widen_to(Rect2(low, high - low))
	return _boxes.near_in(_rows, _near, Rect2(low, high - low), _spacing)

## Chooses the few again for a box round `ROOM` more than the routes asked so far and `box`.
func _widen_to(box: Rect2) -> void:
	if not _read:
		_every_row = _boxes.rows_of(_plans)
		_read = true
	_seen = box if _seen.size.x < 0.0 else _seen.merge(box)
	_room = _seen.grow(ROOM)
	_near = _boxes.near_in(_every_row, _plans, _room, _spacing)
	_rows = _boxes.rows_of(_near)
