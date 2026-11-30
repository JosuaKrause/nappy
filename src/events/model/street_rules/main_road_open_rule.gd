class_name MainRoadOpenRule
extends StreetRule
## **Nothing that closes ground stands on the main road's carriageway** (inbox #1186 in gentle-owl:
## the main road's traffic always runs from the tunnel at its north end to the bridge at its south,
## unhindered): a candidate that blocks the way (`EventPlan.obstructs()`: a body a car cannot pass,
## or a catch that shuts ground where its row holds its place) is refused when its disc
## (`EventPlan.blocking_radius()` round where its body stands, `EventPlan.body_at()`, painted as
## `EventScheduler.block_a_disc()` paints it) covers a carriageway or crossing tile of the main
## road. A row that stands on the sidewalk beside it, or on a side street, is none of this rule's.
## It asks for no plan: the refusal is a fact about the ground alone.
##
## The escape is exempt, since it seals the main road itself (`DaySpec.seals_off_the_main_road()`):
## `StreetInvalidation` composes the rule for a day's walk and not for the walk the escape keeps
## open (`DaySpec.keeps_her_walk_open()`). Model: no node.

var _map: CityMap

func _init(map: CityMap) -> void:
	_map = map

## Overrides StreetRule.reads_the_plans.
func reads_the_plans() -> bool:
	return false

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], _around: Array[EventPlan]) -> bool:
	if not candidate.obstructs():
		return true
	return not _map.main_road_covered_by(candidate.body_at(), candidate.blocking_radius())
