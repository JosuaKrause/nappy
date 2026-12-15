class_name SharedGroundRule
extends StreetRule
## **No row is put down on ground that something standing already takes**: a candidate whose body
## stands (`EventPlan.body_at()`) within `EventScheduler.EVENT_SPACING_ANY` (two tiles) of anything
## the day stands is refused, and a row that walks where it sets out inside what stands (below).
##
## **It is the reading of that spacing over what stands besides the placed rows**: the day's seals
## and the region wall's bodies, planned before the first row is drawn. The room a candidate is
## weighed by (`StreetInvalidation.room_around()`) holds the same distance between two placed rows,
## and is asked among those alone. A soft seal's street is not held, its carriageway still
## walkable, so a draw does reach the sidewalks its two bodies stand on.
##
## **The row gives way, never what stands**: a seal closes a way off the routes, which is a route
## decision, and the row has the rest of its location, its unit's other locations and, at worst,
## one marble less. It is one question for every row, whatever either of the two is.
##
## **A row that walks is a person setting out, and is refused only where a person could not stand**:
## inside what stands, within its body's reach and her own radius (`EventPlan.blocking_radius()` and
## `Tuning.PLAYER_BODY_RADIUS`, where a body stops her), never past the spacing. A walker beside a
## body is a passer-by beside it, as the crowd's are, and its route stops at the tile before a body in
## its way (`PlanBuilder`), so a walk up to a seal ends beside it by design; only a start inside one
## would draw the walker in it. Model: no node.

## The box round each plan this asks of.
var _boxes: PlanBoxes

## The rule over `boxes`, the reading of the plans' boxes its caller keeps for the same plans.
func _init(boxes: PlanBoxes) -> void:
	_boxes = boxes

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], around: Array[EventPlan]) -> bool:
	var at := candidate.body_at()
	var walks := not candidate.stands_still()
	for plan in _boxes.near(Rect2(at, Vector2.ZERO), EventScheduler.EVENT_SPACING_ANY, around):
		if plan == candidate:
			continue
		var limit := EventScheduler.EVENT_SPACING_ANY
		if walks:
			limit = minf(limit, plan.blocking_radius() + Tuning.PLAYER_BODY_RADIUS)
		if plan.distance_from(at) < limit:
			return false
	return true
