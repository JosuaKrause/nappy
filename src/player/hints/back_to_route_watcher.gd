class_name BackToRouteWatcher
extends HintWatcher
## **Back to the tutorial route**: each time she starts to leave day 1's route before she has
## reached the park, a bubble goes up and stands its few seconds like every other. It shows every
## time, and she may walk on regardless (gentle-owl #1253). Armed again once she is back on the
## route. **Ground that touches the park is not off the way to it**
## (`TutorialRoute.touches_its_park()`): the route ends at the park's corner, so the open sidewalk
## along the park is neither route nor a place to be sent back from, with the grass one step away. The route is handed at each walk's start
## (`begin_walk()`), so a retried day 1 watches it afresh.
##
## *Proposed, not asked for*, each open to the player's overturn: **the bubble stands its show
## length and goes, even while she is still off the route**, since a picture held over her head
## for as long as she takes another way is nagging, and she may ignore it; and **it waits
## `OFF_ROUTE_SECONDS` before going up**, so a corner cut does not flash one. A higher hint
## replaces a lower one that is up (`HintWatch`), so the wait does not let the zebra's bubble win
## the moment both apply.
##
## **It carries a straight arrow, and asks only while the arrow is true** (inbox #1830 in
## jolly-llama: arrows only where they give a sensible direction): the direction is a straight walk
## of at most `StraightWalk.STRAIGHT_TILES` tiles from her tile to the route's ground, read from the
## world and re-read every tick the bubble is up. With none (she is on a carriageway, or has turned
## a corner) there is no arrow and no bubble, and a bubble that is up comes down the moment none
## remains or she is back on the route (`is_over()`). *Proposed, not asked for*: the alternatives
## are the U-turn arrow, or the tree alone when no arrow is true.

## Seconds she is off the route before the bubble goes up.
const OFF_ROUTE_SECONDS := 0.6

var _map: CityMap
var _walk: StraightWalk
var _route: TutorialRoute = null
var _direction := Vector2i.ZERO
var _off_for := 0.0
var _armed := true
var _reached_the_park := false

func _init(map: CityMap, walk: StraightWalk) -> void:
	_map = map
	_walk = walk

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
	_direction = Vector2i.ZERO

## The way straight back to the route as of the last tick this watcher was asked; zero for none.
##
## Overrides HintWatcher.direction.
func direction() -> Vector2i:
	return _direction

## Whether she is back on the route or no straight walk reaches it now.
##
## Overrides HintWatcher.is_over.
func is_over(frame: HintFrame) -> bool:
	var tile := _map.world_to_tile(frame.position())
	return _route.runs_over(tile) or _route.touches_its_park(tile) or _way_back(frame) == Vector2i.ZERO

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	if _route == null or _reached_the_park:
		return false
	var tile := _map.world_to_tile(frame.position())
	if _route.has_in_its_park(tile):
		_reached_the_park = true
		return false
	if _route.runs_over(tile) or _route.touches_its_park(tile):
		_off_for = 0.0
		_armed = true
		_direction = Vector2i.ZERO
		return false
	_off_for += frame.delta()
	_direction = _way_back(frame)
	return _off_for >= OFF_ROUTE_SECONDS and _armed and _direction != Vector2i.ZERO

func _way_back(frame: HintFrame) -> Vector2i:
	return _walk.toward(_map.world_to_tile(frame.position()), _route.runs_over, frame.heading())

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false
