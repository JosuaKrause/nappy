class_name GroundAheadRule
extends StreetRule
## **What lies on the ground ahead of a row lies on the ground it stands on, and on nobody's** (`LookSpec.with_ground_ahead()`:
## the leaves the man with the leaf blower has blown together). A candidate is refused where neither way along its street
## has ground for them (`PlanBuilder.has_ground_ahead()`: two or three tiles in a hundred, most of them between a park's
## trees), and where something that stands still would stand on the heap of another row
## (`BodyStance.heap_ahead()`), whichever of the two is the candidate. **Everybody is asked by the ground they stand on**, a
## parked vehicle by all of the ground it keeps her off, the strip hidden behind it included, since its middle is far
## from its end. Who walks through the leaves is not asked, nor who stands only in the dust that flies off them.
##
## The rows with something ahead of them are found once a list announced (`StreetRule.reads_among()`), since nearly every
## candidate asks only about those. Model: no node.

var _map: CityMap
## The plans of the list announced that have something lying ahead of them, once `_known`.
var _laid: Array[EventPlan] = []
var _known := false

func _init(map: CityMap) -> void:
	_map = map

## Overrides StreetRule._read_afresh.
func _read_afresh() -> void:
	_known = false

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], around: Array[EventPlan]) -> bool:
	if candidate.row().look().has_ground_ahead() and not has_room_ahead(candidate, around):
		return false
	for plan in _laid_among(around):
		if plan != candidate and _stands_on(candidate, BodyStance.of_plan(_map, plan).heap_ahead()):
			return false
	return true

## Whether what lies ahead of `candidate`, the way it faces, has the ground it needs and nobody of `around` stands on it.
func has_room_ahead(candidate: EventPlan, around: Array[EventPlan]) -> bool:
	var stance := BodyStance.of_plan(_map, candidate)
	if not PlanBuilder.has_ground_ahead(_map, stance):
		return false
	for plan in around:
		if plan != candidate and _stands_on(plan, stance.heap_ahead()):
			return false
	return true

## Whether `plan` stands still on `heap`: its place is there, which is all of a row with no body, or ground it covers.
static func _stands_on(plan: EventPlan, heap: Rect2) -> bool:
	if not plan.is_placed() or not plan.stands_still():
		return false
	var its := plan.shut_ground() if plan.stands_on_its_ground() else plan.body_ground()
	return heap.has_point(plan.body_at()) or its.overlaps(ShutGround.rect(heap))

## The placed plans of `around` that have something lying ahead of them.
func _laid_among(around: Array[EventPlan]) -> Array[EventPlan]:
	if _known and is_announced(around):
		return _laid
	var laid: Array[EventPlan] = []
	for plan in around:
		if plan.is_placed() and plan.row().look().has_ground_ahead():
			laid.append(plan)
	_laid = laid
	_known = is_announced(around)
	return laid
