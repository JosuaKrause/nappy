class_name WayToRoute
extends RefCounted
## **Which way day 1's tutorial route lies from a tile off it, and how far**, which the wrong-way
## bubble's arrow answers (`BackToRouteWatcher`), as `WayBack` is to the turn-back bubble: testable with no
## watcher. The way itself is `WayOnFoot`'s, led to every tile of the route (`TutorialRoute.ground()`), with
## today's closed tiles and soft-sealed tiles shut. Both are written at dawn and never during a walk, so its field
## cannot go stale. A carriageway is ground like any other in it: she is standing on one.
##
## **The field is swept once the day is planned** (`get_ready()`, which is asked while she still waits inside her
## home), not in `begin_walk()`, since the day's seals are written after the walk begins; or, on a start with no
## such wait, on the first question of the walk, its first tick, since the watcher asks `steps_from()`
## of her tile every tick, on the route as off it. Never at the moment she steps off the route. A walk with no route sweeps
## nothing.
##
## *Proposed, not asked for*, open to the player's overturn: the field knows the day's closures and seals and no
## other body, which stands on a sidewalk she already passed on her way out.

var _map: CityMap
var _route: TutorialRoute = null
var _on_foot: WayOnFoot
var _swept := false

func _init(map: CityMap) -> void:
	_map = map
	_on_foot = WayOnFoot.new(map)

## Starts a walk with `route` (null for none): the last walk's field is forgotten.
func begin_walk(route: TutorialRoute) -> void:
	_route = route
	_on_foot.forget()
	_swept = false

## Sweeps the field now, so that the walk's first question finds it.
func get_ready() -> void:
	if _route != null:
		_sweep()

## How many tiles she walks from `tile` to the route's ground: 0 on it; below zero where there is no walk or no
## route (`WayOnFoot.steps_from()`).
func steps_from(tile: Vector2i) -> int:
	if _route == null:
		return WayOnFoot.NO_WAY
	_sweep()
	return 0 if _route.runs_over(tile) else _on_foot.steps_from(tile)

## The screen step from `tile` toward the route, one step nearer; zero on the route and where no walk back
## exists. Along the street she is on, and elsewhere the longest way of two, of two equal the one more against
## `heading` (`WayOnFoot.toward()`).
func toward(tile: Vector2i, heading: Vector2) -> Vector2i:
	if steps_from(tile) <= 0:
		return Vector2i.ZERO
	return _on_foot.toward(tile, heading)

func _sweep() -> void:
	if _swept:
		return
	_swept = true
	_on_foot.lead_to(_route.ground().keys(), _map.tiles_shut_to(Mover.CLOSED | Mover.SOFT_SEALS))
