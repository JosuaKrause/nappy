class_name PlanBoxes
extends RefCounted
## **What a candidate's room is weighed among hundreds of placed plans by, kept for each plan**: the
## box round everything it measures a distance from (`EventPlan.bounds()`), the reach of its field
## (`EventPlan.field_reach()`) and whether it is placed, made again only where the plan has changed
## (`EventPlan.line_version()`, which moves wherever a plan's place or route does). A plan whose box
## is far from the candidate's is not asked its gap (`StreetInvalidation.room_around()`), and what a
## plan says of itself is read off one kept entry, where `bounds()` makes an array and a rectangle
## and each question of the plan is a call. Model: no node.

## Where each number of an entry stands: the version it was made at, the box's left, top, right and
## bottom, the field's reach, and 1 for a placed plan.
const VERSION := 0
const LEFT := 1
const TOP := 2
const RIGHT := 3
const BOTTOM := 4
const FIELD_REACH := 5
const PLACED := 6

## Plan -> its entry.
var _entries := {}

## **The entry of `plan`**, as `plan` answers now: the box is its `bounds()` and has no meaning for a
## plan that is not placed (`PLACED` is 0 there).
func entry_of(plan: EventPlan) -> PackedFloat64Array:
	var entry: PackedFloat64Array = _entries.get(plan, PackedFloat64Array())
	if entry.is_empty() or int(entry[VERSION]) != plan.line_version():
		entry = _make(plan)
		_entries[plan] = entry
	return entry

## **Makes the entries of `plans` now**, at a moment the caller picks, so the ask that would make them
## finds them made. Said as often as the caller likes: an entry is made again only where its plan
## changed.
func read_ahead(plans: Array[EventPlan]) -> void:
	for plan in plans:
		entry_of(plan)

static func _make(plan: EventPlan) -> PackedFloat64Array:
	var entry := PackedFloat64Array([plan.line_version(), 0.0, 0.0, 0.0, 0.0, plan.field_reach(), 0.0])
	if plan.is_placed():
		var box := plan.bounds()
		entry[LEFT] = box.position.x
		entry[TOP] = box.position.y
		entry[RIGHT] = box.end.x
		entry[BOTTOM] = box.end.y
		entry[PLACED] = 1.0
	return entry
