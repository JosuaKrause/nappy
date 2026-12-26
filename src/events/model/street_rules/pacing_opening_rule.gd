class_name PacingOpeningRule
extends StreetRule
## **The opening a pacing man's beat leaves is ground in its own right**: the rows reaching one route
## street are asked together whether a walk along it survives, so nothing stands in the one end the
## man shouting is away from (`_leaves_a_pacing_beats_opening()`).

var _map: CityMap
var _corridor: Corridor

func _init(map: CityMap, corridor: Corridor) -> void:
	_map = map
	_corridor = corridor

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], around: Array[EventPlan]) -> bool:
	return _leaves_a_pacing_beats_opening(candidate, _map, _corridor, around)

## **A pacing row leaves the line open for part of its beat.** *"Time pass — don't route around
## them"* (PLAYTEST-71): a man walking two hundred and fifty pixels of footway and back is a timing
## problem rather than a routing one, so the ground he denies is the ground his beat **never** leaves
## free, and a line that is clear at some phase of the loop can simply wait for him.
##
## That reading is what makes the beat's opening worth protecting, and it is the whole of what the
## probe finds broken: not a beat that closes a street by itself — the intersection over a walk is
## far smaller than the disc — but a beat whose one open end has something else standing in it.
## *"No other row's reach covers that open end."*
##
## So on a route street carrying a pacing row, the rows reaching it are asked **together** whether a
## walk from one junction to the other survives. Both directions of the collision are the same
## question and this is asked in both: a pacing row is refused ground where the rows already there
## would close its opening, and a standing row is refused the opening a pacing row already leaves.
##
## **A body is counted as she meets it**: where it stands on its street, with her own body beside it, so a van across
## its sidewalk shuts that sidewalk though what it charges her for covers one of its tiles. `RouteSidewalkRule` reads a
## body the same way and through the same functions.
##
## **It is scoped to the streets a pacing row actually stands on**, which is what keeps it from
## being a second, wider copy of the width rule. Two standing rows closing a street between them is
## a different shape with a different answer, and the milestone does not write a rule for it.
static func _leaves_a_pacing_beats_opening(candidate: EventPlan, map: CityMap, corridor: Corridor,
		already: Array[EventPlan]) -> bool:
	if not corridor or not candidate.counts_against_the_line():
		return true
	var reach := RouteSidewalkRule.lane_reach_of(candidate.row())
	var streets := {}
	var here := map.street_network().segment_containing(map.world_to_tile(candidate.placed_at()))
	if candidate.paces_a_beat() and here and corridor.depth(here.tile_rect().position) == 0:
		streets[here.key()] = here
	for plan in already:
		if plan == candidate or not plan.paces_a_beat() or not plan.counts_against_the_line():
			continue
		var theirs := map.street_network().segment_containing(map.world_to_tile(plan.placed_at()))
		if not theirs or corridor.depth(theirs.tile_rect().position) != 0:
			continue
		if candidate.reach_touches(map.tile_rect_to_world(theirs.tile_rect()), reach):
			streets[theirs.key()] = theirs

	for key: Vector3i in streets:
		var segment: StreetNetwork.Segment = streets[key]
		var rect := map.tile_rect_to_world(segment.tile_rect())
		var standing: Array[EventPlan] = [candidate]
		for plan in already:
			if plan == candidate or not plan.counts_against_the_line():
				continue
			if plan.reach_touches(rect, RouteSidewalkRule.lane_reach_of(plan.row())):
				standing.append(plan)
		if _closes_the_street(map, segment, standing):
			return false
	return true

## Whether these rows between them leave no walk from one end of a street to the other.
##
## Stated over the street's own ground — both pavements, the carriageway between the kerbs left out
## because a line may not cross there anyway (*"in-block crossings are possible in game but
## shouldn't be counted on by the routing algorithm"*) — and over a four-connected walk, so a
## barrier laid diagonally counts as closing a street exactly as a straight band does. What the rows
## charge her for and their bodies are asked of one walk: the beat takes one sidewalk and the van the
## other, and neither shuts the street alone.
static func _closes_the_street(map: CityMap, segment: StreetNetwork.Segment,
		rows: Array[EventPlan]) -> bool:
	return RouteSidewalkRule.closes_the_run(map, segment.tile_rect(), segment.horizontal, rows,
			RouteSidewalkRule.bodies_of(map, rows))
