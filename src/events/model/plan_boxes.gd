class_name PlanBoxes
extends RefCounted
## **Which placed plans could matter to a stretch of ground**: each plan's box (the box round
## everything it measures a distance from and its body, `EventPlan.bounds_with_its_body()`), the reach of its field
## (`EventPlan.field_reach()`) and whether it is placed, kept for each plan asked of by its
## `line_version()` (which moves wherever a plan's place or route does) and made again only where it
## changed. `near()` leaves out the plans whose box is at least their reach from a box: **exact, not
## an estimate**, since a plan's gap to anything inside a box is at least the gap between the boxes
## and a plan matters to a gap only below the larger of the spacing asked about and its field's
## reach, so the answer holds every plan a question about that ground could refuse or spend a gap
## on (`StreetInvalidation.room_around()`, `NearbyPlans`). The entries are kept in packed numbers, a
## lookup where `bounds()` makes an array and a rectangle, which is what the hundreds of plans of a
## day's walk are asked in a tick. Model: no node.

## Slack on every comparison against a reach, in px, so a rounding of a distance the plan itself
## works out never leaves a plan out that it would have counted.
const SLACK := 0.5

## Where each number of an entry stands.
const _VERSION := 0
const _LEFT := 1
const _TOP := 2
const _RIGHT := 3
const _BOTTOM := 4
const _FIELD_REACH := 5
const _PLACED := 6

## How many numbers a plan has in `rows_of()`.
const ROW := 5

## Plan -> its entry.
var _entries := {}

## **The placed plans among `plans` whose box is less than `maxf(spacing, their field's reach)`
## from `box`**, in their order: the ones a question about the ground inside `box` has to ask of,
## where `spacing` is the largest distance the question reads of any plan.
func near(box: Rect2, spacing: float, plans: Array[EventPlan]) -> Array[EventPlan]:
	var found: Array[EventPlan] = []
	var right := box.end.x
	var bottom := box.end.y
	for plan in plans:
		var entry := _entry_of(plan)
		if entry[_PLACED] == 0.0:
			continue
		var reach := maxf(spacing, entry[_FIELD_REACH]) + SLACK
		var across := maxf(maxf(entry[_LEFT] - right, box.position.x - entry[_RIGHT]), 0.0)
		var down := maxf(maxf(entry[_TOP] - bottom, box.position.y - entry[_BOTTOM]), 0.0)
		if across * across + down * down < reach * reach:
			found.append(plan)
	return found

## **The entries of `plans` as one run of numbers**, for `near_in()`: five to a plan, its box's left,
## top, right and bottom and the reach of its field, a field of -1 for a plan that is not placed.
## Read once for the plans as they stand, so a run of questions about them reads no plan again.
func rows_of(plans: Array[EventPlan]) -> PackedFloat64Array:
	var rows := PackedFloat64Array()
	rows.resize(plans.size() * ROW)
	var at := 0
	for plan in plans:
		var entry := _entry_of(plan)
		rows[at] = entry[_LEFT]
		rows[at + 1] = entry[_TOP]
		rows[at + 2] = entry[_RIGHT]
		rows[at + 3] = entry[_BOTTOM]
		rows[at + 4] = entry[_FIELD_REACH] if entry[_PLACED] != 0.0 else -1.0
		at += ROW
	return rows

## **`near()` over `rows`**, the run `rows_of()` made of `plans`: the same plans in the same order
## by the same comparison, without asking a plan or the entries again. The plans are as they stood
## when `rows` was read.
func near_in(rows: PackedFloat64Array, plans: Array[EventPlan], box: Rect2,
		spacing: float) -> Array[EventPlan]:
	var found: Array[EventPlan] = []
	var right := box.end.x
	var bottom := box.end.y
	var at := 0
	for i in plans.size():
		var field := rows[at + 4]
		if field >= 0.0:
			var reach := maxf(spacing, field) + SLACK
			var across := maxf(maxf(rows[at] - right, box.position.x - rows[at + 2]), 0.0)
			var down := maxf(maxf(rows[at + 1] - bottom, box.position.y - rows[at + 3]), 0.0)
			if across * across + down * down < reach * reach:
				found.append(plans[i])
		at += ROW
	return found

## **Makes the entries of `plans` now**, at a moment the caller picks, so the question that would
## make them finds them made. Said as often as the caller likes: an entry is made again only where
## its plan changed.
func read_ahead(plans: Array[EventPlan]) -> void:
	for plan in plans:
		_entry_of(plan)

func _entry_of(plan: EventPlan) -> PackedFloat64Array:
	var entry: PackedFloat64Array = _entries.get(plan, PackedFloat64Array())
	if entry.is_empty() or int(entry[_VERSION]) != plan.line_version():
		entry = _make(plan)
		_entries[plan] = entry
	return entry

static func _make(plan: EventPlan) -> PackedFloat64Array:
	var entry := PackedFloat64Array([plan.line_version(), 0.0, 0.0, 0.0, 0.0, plan.field_reach(), 0.0])
	if plan.is_placed():
		var box := plan.bounds_with_its_body()
		entry[_LEFT] = box.position.x
		entry[_TOP] = box.position.y
		entry[_RIGHT] = box.end.x
		entry[_BOTTOM] = box.end.y
		entry[_PLACED] = 1.0
	return entry
