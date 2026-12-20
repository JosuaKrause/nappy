class_name FixtureGroundRule
extends StreetRule
## **No body that stands still stands over the foot of one of the city's fixtures**: a candidate she
## cannot walk through that holds its place (a parked van, a stall, a man shouting) is refused where a
## piece of the ground it takes, as it stands on its street (`BodyStance.pieces()`), reaches a foot
## (`CityFixtures.has_a_foot_under()`). The fixtures are the city's and fixed for the run while the
## events are the day's, so the row gives way and never the lamp.
##
## **It is the half of the refusal a tile cannot say.** `RowGround` offers no row a fixture's own tile,
## and a body wider than its tile reaches over a foot from the tile beside it: day 10's riot van, 44 px
## round, from another tile of the lamp's corner.
##
## **People standing in ranks are not asked** (`EventDef.stands_in_ranks()`: the protest, the
## firefight): they fill a crossing from curb to curb, and a lamp among them is what a street with a
## crowd in it looks like. Nor is what moves, which is past in a moment, nor what has no body, which she
## and everybody else walk through.
##
## It asks for no plan: the refusal is a fact about the ground alone. Model: no node.

var _map: CityMap

func _init(map: CityMap) -> void:
	_map = map

## Overrides StreetRule.reads_the_plans.
func reads_the_plans() -> bool:
	return false

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], _around: Array[EventPlan]) -> bool:
	var row := candidate.row()
	if not row.has_a_body() or not candidate.stands_still() or row.stands_in_ranks():
		return true
	return not _map.fixtures().has_a_foot_under(BodyStance.of_plan(_map, candidate).pieces())
