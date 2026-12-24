class_name GroundAheadRule
extends StreetRule
## **What lies on the ground ahead of a row lies on the ground it stands on, and on nobody's** (`LookSpec.with_ground_ahead()`:
## the leaves the man with the leaf blower has blown together). A candidate is refused where neither way along its street
## has ground for them (`PlanBuilder.has_ground_ahead()`: about one tile in a hundred, beside a tree's pit or on the last
## tile of a corner), and where what stands still would have its place in the leaves of another row
## (`EventPlan.body_at()`), whichever of the two is the candidate. Who walks through them is not asked, nor what only
## reaches over them, a café's outer table: they lie flat under everything.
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
	if candidate.row().look().has_ground_ahead():
		var stance := BodyStance.of_plan(_map, candidate)
		if not PlanBuilder.has_ground_ahead(_map, stance):
			return false
		for plan in around:
			if plan != candidate and _stands_in(plan, stance.ground_ahead()):
				return false
	for plan in _laid_among(around):
		if plan != candidate and _stands_in(candidate, BodyStance.of_plan(_map, plan).ground_ahead()):
			return false
	return true

## Whether `plan` stands still and has its place in `ground`.
static func _stands_in(plan: EventPlan, ground: Rect2) -> bool:
	return plan.is_placed() and plan.stands_still() and ground.has_point(plan.body_at())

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
