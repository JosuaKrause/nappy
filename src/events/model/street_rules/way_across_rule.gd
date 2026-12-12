class_name WayAcrossRule
extends StreetRule
## **A way across stays at every junction box a route crosses** (`RouteLineGround.keeps_the_ways_across()`):
## for each sidewalk of each route street, a place against the buildings across the street stays free
## of everything placed that is loud or lethal, and joined to her line over free ground, so that when
## the dog walker comes down her line she can cross, wait out of his reach and come back
## (PLAYTEST-71 1: "the player can cross the street, wait, then come back without ever getting excited
## by it"). *(inbox #2139 in gentle-badger: "it's not about the thought. it's about the route. a dog
## walker and a leaf blower can't be placed in a way that leaves no valid path while on the path".)*
##
## A plan is refused only where it takes the last way across of a line that had one among what
## stands; a line the city's own ground leaves none refuses nothing. It is asked straight after
## `RouteLineRule`, whose flood it reads kept. Asked of every row `StreetInvalidation` judges, and of
## the park spoilers and the scars (`DawnContext.keeps_the_routes()`); the loudspeaker masts count
## against no line (`EventPlan.counts_against_the_line()`, inbox #684 in coral-lark: "Exempt like fixed
## masts") and so stay out. Model: no node.

var _ground: RouteLineGround

func _init(ground: RouteLineGround) -> void:
	_ground = ground

## Overrides StreetRule.begin_ask.
##
## The question asked a route piece at a time (`RoutePieceAsk`); null for a candidate that does not
## count against the line, which the rule lets stand without a question, and for a walk with no
## route tree.
func begin_ask(candidate: EventPlan, _tile: Vector2i, _placed: Array[EventPlan],
		around: Array[EventPlan]) -> RuleAsk:
	if not _ground.has_routes() or not candidate.counts_against_the_line():
		return null
	return RoutePieceAsk.new(_ground, candidate,
			func(piece: int) -> bool: return _ground.keeps_the_ways_across(piece, candidate, around))

## Overrides StreetRule.allows.
##
## The ask of `begin_ask()` finished.
func allows(candidate: EventPlan, tile: Vector2i,
		placed: Array[EventPlan], around: Array[EventPlan]) -> bool:
	var ask := begin_ask(candidate, tile, placed, around)
	if ask == null:
		return true
	ask.finish()
	return ask.allowed()
