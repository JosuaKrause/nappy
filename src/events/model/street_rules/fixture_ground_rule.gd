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
## round, from another tile of the lamp's corner. **A parked vehicle lies over several tiles, and a roadblock's barriers
## reach across the street**, so both are refused where their ground reaches a street tree's pit as well
## (`BodySpec.keeps_off_tree_pits()`, `CityFixtures.has_a_pit_under()`).
##
## **People standing in ranks are not asked** (`EventDef.stands_in_ranks()`: the protest, the
## firefight): they fill a crossing from curb to curb, and a lamp among them is what a street with a
## crowd in it looks like. Nor is what moves, which is past in a moment, nor what has no body, which she
## and everybody else walk through.
##
## It asks for no plan: the refusal is a fact about the ground alone, so a body stood with no plan is
## asked the same way (`stands_over_a_foot()`). Model: no node.

var _map: CityMap

func _init(map: CityMap) -> void:
	_map = map

## Overrides StreetRule.reads_the_plans.
func reads_the_plans() -> bool:
	return false

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], _around: Array[EventPlan]) -> bool:
	if not candidate.stands_still():
		return true
	return not stands_over_a_foot(candidate.row(), candidate.placed_at(), candidate.faces())

## **Whether a body of `row` that stands still at `at`, sited facing `facing`, stands over the foot
## of a fixture, or one that keeps off the pits over a tree's**: the one question the rule asks of a candidate, and what whoever stands a body
## without a plan asks before it does (`ResistanceDirector`, for the task's van and the man
## shouting). A row with no body, and people in ranks, stand over nothing.
func stands_over_a_foot(row: EventDef, at: Vector2, facing: Vector2) -> bool:
	if not row.has_a_body() or row.stands_in_ranks():
		return false
	var stance := BodyStance.of(_map, row, at, facing)
	return _is_in_a_pit(row, stance) or _map.fixtures().has_a_foot_under(stance.pieces())

## **Whether such a body lies over a tree's pit**, the part of `stands_over_a_foot()` that no light can answer: what a
## region wall asks on its own, since a light in a wall is taken down and a tree is not (`SealPlanner.place_hard_on()`).
func stands_in_a_pit(row: EventDef, at: Vector2, facing: Vector2) -> bool:
	if not row.has_a_body() or row.stands_in_ranks():
		return false
	return _is_in_a_pit(row, BodyStance.of(_map, row, at, facing))

func _is_in_a_pit(row: EventDef, stance: BodyStance) -> bool:
	if not row.body().keeps_off_tree_pits():
		return false
	var ground := stance.parked_ground() if row.body().stands_on_its_ground() else stance.ground_it_covers().box()
	return _map.fixtures().has_a_pit_under(ground)
