class_name KeptRoadRule
extends StreetRule
## **Nothing the day places shuts the road of a street kept open for the fire's engine** (`FireStreets`): a candidate that
## blocks the way (`EventPlan.obstructs()`) is refused where the ground it shuts (`EventPlan.shut_ground()`) covers a
## tile of such a street's road. What stands on the sidewalk beside it is none of this rule's. It asks for no plan: the
## refusal is a fact about the ground alone. Model: no node.

var _map: CityMap
var _streets: FireStreets

func _init(map: CityMap, streets: FireStreets) -> void:
	_map = map
	_streets = streets

## Overrides StreetRule.reads_the_plans.
func reads_the_plans() -> bool:
	return false

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], _around: Array[EventPlan]) -> bool:
	if not candidate.obstructs():
		return true
	for tile in candidate.shut_ground().tiles_within(_map.grid()):
		if not (_map.is_carriageway(tile) or _map.is_crossing(tile)):
			continue
		var street := _map.street_network().segment_containing(tile)
		if street != null and _streets.keeps_open(street.key()):
			return false
	return true
