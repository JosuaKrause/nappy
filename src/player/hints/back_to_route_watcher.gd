class_name BackToRouteWatcher
extends HintWatcher
## **Back to the tutorial route**: each time she starts to leave day 1's route before she has
## reached the park, a bubble goes up and stands its few seconds like every other. It shows every
## time, and she may walk on regardless (gentle-owl #1253). Armed again once she is back on the
## route. The route is handed at each walk's start (`begin_walk()`), so a retried day 1 watches it
## afresh.
##
## *Proposed, not asked for*, each open to the player's overturn: **the bubble stands its show
## length and goes, even while she is still off the route**, since a picture held over her head
## for as long as she takes another way is nagging, and she may ignore it; and **it waits
## `OFF_ROUTE_SECONDS` before going up**, so a corner cut does not flash one. A higher hint
## replaces a lower one that is up (`HintWatch`), so the wait does not let the zebra's bubble win
## the moment both apply.

## Seconds she is off the route before the bubble goes up.
const OFF_ROUTE_SECONDS := 0.6

var _map: CityMap
var _route: TutorialRoute = null
var _off_for := 0.0
var _armed := true
var _reached_the_park := false

func _init(map: CityMap) -> void:
	_map = map

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.BACK_TO_ROUTE

## Overrides HintWatcher.every_time.
func every_time() -> bool:
	return true

## Overrides HintWatcher.begin_walk.
func begin_walk(route: TutorialRoute) -> void:
	_route = route
	_off_for = 0.0
	_armed = true
	_reached_the_park = false

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	if _route == null or _reached_the_park:
		return false
	var tile := _map.world_to_tile(frame.position())
	if _route.has_in_its_park(tile):
		_reached_the_park = true
		return false
	if _route.runs_over(tile):
		_off_for = 0.0
		_armed = true
		return false
	_off_for += frame.delta()
	return _off_for >= OFF_ROUTE_SECONDS and _armed

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false
