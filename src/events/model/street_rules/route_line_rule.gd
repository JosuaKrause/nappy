class_name RouteLineRule
extends StreetRule
## **Her line is followed from a route's junction box onto the sidewalks she walks to it and from
## it** (`RouteLineGround.keeps_her_line()`, the flood and what it reads of each plan): rows that
## each leave a free tile at the box and a free row along the sidewalk, and between them leave the two
## unjoined, are refused. Her line asked of one candidate, a route piece a step (`begin_ask()`).
## *(inbox #1461 in silky-lemur: "sure", to a rule that follows her line the way the free-line probe
## does, from the crossing onto her sidewalk, for every row that lands near her route.)*
##
## What it refuses is the line only; the way across the street the same flood answers is
## `WayAcrossRule`'s question, and the announced list is the ground's, told once. Model: no node.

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
			func(piece: int) -> bool: return _ground.keeps_her_line(piece, candidate, around))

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
