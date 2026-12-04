class_name WayToParkWatcher
extends HintWatcher
## **The way to the park**, day 1's first lesson: the bubble goes up when play starts, right after
## the opening shot has shown the park, and again when the tutorial park first comes into her view,
## the one moment the picture matches what is on screen; it stops once she is in the park
## (curly-moose #819: a direction to a park on day 1). The route is handed at each walk's start
## (`begin_walk()`), so a retried day 1 shows both from the start again. **On a route she has walked
## before** (`TutorialRoute.is_walked_again()`, day 2's) **the start shows nothing**: she is heading
## for a park she remembers, and the one show a clean day 1 leaves belongs to the new park when it
## comes into view.
##
## *Proposed, not asked for*, open to the player's overturn: **those two moments, not every
## junction the route passes**, since a picture with no arrow at a junction where no park is in
## sight says nothing about which way and spends the lesson's shows before she is past the second
## junction (the plainer alternative is the start alone).

var _map: CityMap
var _view: VisibleView
var _route: TutorialRoute = null
var _park := Rect2()
var _start_due := false
var _sight_due := false
var _in_the_park := false

func _init(map: CityMap, view: VisibleView) -> void:
	_map = map
	_view = view

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.WAY_TO_PARK

## Overrides HintWatcher.begin_walk.
func begin_walk(route: TutorialRoute) -> void:
	_route = route
	_start_due = route != null and not route.is_walked_again()
	_sight_due = route != null
	_in_the_park = false
	if route != null:
		_park = _map.tile_rect_to_world(CityMap.block_rect(route.park_block()))

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	if _route == null or _in_the_park:
		return false
	if _route.has_in_its_park(_map.world_to_tile(frame.position())):
		_in_the_park = true
		return false
	return _start_due or (_sight_due and _view.sees_any(_park))

## Overrides HintWatcher.shown.
func shown() -> void:
	_start_due = false
	if _view.sees_any(_park):
		_sight_due = false
