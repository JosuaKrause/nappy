class_name BackToRouteWatcher
extends HintWatcher
## **The wrong-way bubble** on day 1, before she has reached the park: the park tree with the U-turn
## arrow, its head pointing the way to go. Each time she goes the wrong way a bubble goes up and stands
## its few seconds like every other; it shows every time, and she may walk on regardless
## (gentle-owl #1253). Going the wrong way is answered with the turn-around and never with the
## crosswalk (inbox #1951 in mossy-hare). One bubble, two cases, one hint (`HintKind.Kind.BACK_TO_ROUTE`):
##
## - **Off the route**: she has stood off the route's ground (`TutorialRoute.runs_over()`: any ground,
##   a carriageway and a corner's far side included) for `OFF_ROUTE_SECONDS` without a break. The
##   arrow is `WayToRoute.toward()`: the first step of the shortest walk back.
## - **On the route, walking it backwards**: she stands `BACK_TILES` steps or more behind her furthest
##   point along it (`TutorialRoute.steps_along()`, flat across a street and one step in a junction
##   box, so crossing, changing sidewalk, a lesson's short retreat and everything in a box never
##   count: no position on the way from the door to the park may ask, speckled-elk #1811). The arrow
##   is `TutorialRoute.way_on()`.
##
## **The words say which of two ways she is on** (`about()`), read as the bubble goes up and held while it
## stands. Where the street is shut (`ShutStreets.is_shut()`: asked off the route only) she is told it
## does not look right (`SHUT_WAY`); everywhere else the way she is on goes on somewhere, the route walked
## backwards included, and she only says it is not the way she planned (inbox #2494 in mossy-lark).
##
## **Beside the park nothing asks and a bubble that is up comes down**
## (`TutorialRoute.is_beside_its_park()`): the park is in sight and a step off, so nothing she does
## there is the wrong way. Nor does it ask on a tick she already walks the arrow's way
## (`ALONG_COSINE`): she has turned. The route is handed at each walk's start (`begin_walk()`), so a
## retried day 1 watches it afresh.
##
## **An arrow is true or it is not there** (inbox #1830 in jolly-llama): the direction is read from the
## route and the world every tick and never from her heading, which only says whether to speak. With
## none there is no bubble, and a bubble that is up loses its arrow the tick its direction is another one than
## it went up with, or she stands off the route with no way back (`is_over()`), and keeps it while she stands on
## the route again, an arrow she follows staying to the end. It is obsolete once she has walked
## `WALKED_BACK_PIXELS` the arrow's way (inbox #1860 in speckled-ibis) or is beside the park (`is_obsolete()`).
##
## **One bubble per time she goes wrong**: going up disarms the watcher, and it is armed again by one
## step the right way on the route, further along than the lowest point she stood at since the bubble
## went up. A walk back along the route that then steps off its start is one time, not two.
##
## *Proposed, not asked for*, each open to the player's overturn: the bubble stands its show length and
## goes even while she is still wrong, since a picture held over her for as long as she takes another
## way is nagging; it waits `OFF_ROUTE_SECONDS` off the route, so a corner cut does not flash one; six
## steps behind is the measure of backwards. The crosswalk's bubble stays down while she is off the route
## before the park (`UseZebraWatcher`), so it neither flashes during the wait nor follows the bubble.

## The case (`about()`) of a bubble that went up on a street that is shut.
const SHUT_WAY := &"shut_way"
## Seconds she is off the route before the bubble goes up.
const OFF_ROUTE_SECONDS := 0.6
## How many steps behind her furthest point along the route she is walking it backwards: six, two
## seconds of walking, more than any retreat a lesson asks of her (the delivery van, the dog walker).
const BACK_TILES := 6
## How much of her heading must lie along the arrow for her to be walking its way already: the cosine
## of the angle between them.
const ALONG_COSINE := 0.7
## How far, in pixels, she walks the arrow's way from her furthest point against it before the bubble
## comes down: a quarter tile, the turn-back bubble's own measure.
const WALKED_BACK_PIXELS := 8.0

var _map: CityMap
var _way: WayToRoute
var _streets: ShutStreets
var _route: TutorialRoute = null
var _off_for := 0.0
var _armed := true
var _reached_the_park := false
var _beside_the_park := false
## Whether she stands on the route's ground as of the last tick.
var _on_the_route := false
## Where she is along the route, in steps: on it her tile's `steps_along()`, off it the last route
## tile's less the walk back, and the furthest this has been while armed and the lowest since the
## bubble went up.
var _position := 0
var _last_on_the_route := 0
var _furthest := 0
var _lowest := 0
var _direction := Vector2i.ZERO
var _shown_direction := Vector2i.ZERO
## Her tile as of the last tick, and the case of the bubble as it went up.
var _tile := Vector2i.ZERO
var _about := &""
## Her position in pixels, and its coordinate along the shown arrow furthest against it since the
## bubble went up.
var _where := Vector2.ZERO
var _furthest_against := 0.0

func _init(map: CityMap, way: WayToRoute, streets: ShutStreets) -> void:
	_map = map
	_way = way
	_streets = streets

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.BACK_TO_ROUTE

## Overrides HintWatcher.pre_empts.
func pre_empts() -> bool:
	return true

## Overrides HintWatcher.every_time.
func every_time() -> bool:
	return true

## Overrides HintWatcher.get_ready.
func get_ready() -> void:
	_way.get_ready()

## Overrides HintWatcher.begin_walk.
func begin_walk(route: TutorialRoute) -> void:
	_route = route
	_way.begin_walk(route)
	_off_for = 0.0
	_armed = true
	_reached_the_park = false
	_beside_the_park = false
	_on_the_route = false
	_position = 0
	_last_on_the_route = 0
	_furthest = 0
	_lowest = 0
	_direction = Vector2i.ZERO
	_shown_direction = Vector2i.ZERO
	_about = &""

## `SHUT_WAY` for a bubble that went up on a shut street, empty for any other.
##
## Overrides HintWatcher.about.
func about() -> StringName:
	return _about

## The way back as of the last tick this watcher was asked: along the route off it or behind on it, none
## where there is none (she stands on the route again, which does not take an arrow she has followed off
## the cloud: `is_over()`).
##
## Overrides HintWatcher.way.
func way() -> ThoughtWay:
	return ThoughtWay.back(_direction)

## Whether the arrow has stopped being true: its direction is another one than the bubble went up with,
## or she has stood off the route for `OFF_ROUTE_SECONDS` and no walk back exists. **A direction of none
## while she stands on the route is not an untrue arrow**: she has followed it, and an arrow she is
## following stays to the end. Reads what `asks()` worked out this tick.
##
## Overrides HintWatcher.is_over.
func is_over(_frame: HintFrame) -> bool:
	if _direction == Vector2i.ZERO:
		return not _on_the_route and _off_for >= OFF_ROUTE_SECONDS
	return _direction != _shown_direction

## Whether she already does what the bubble asks: she is beside the park or in it, or has walked the
## arrow's way. Reads what `asks()` worked out this tick.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(_frame: HintFrame) -> bool:
	if _route == null or _reached_the_park or _beside_the_park:
		return true
	return _along_of(_where) - _furthest_against >= WALKED_BACK_PIXELS

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	if _route == null or _reached_the_park:
		return false
	_where = frame.position()
	if _shown_direction != Vector2i.ZERO:
		_furthest_against = minf(_furthest_against, _along_of(_where))
	var tile := _map.world_to_tile(_where)
	_tile = tile
	var walk_back := _way.steps_from(tile)
	_direction = Vector2i.ZERO
	if _route.has_in_its_park(tile):
		_reached_the_park = true
		return false
	_beside_the_park = _route.is_beside_its_park(tile)
	var on_the_route := _route.runs_over(tile)
	_on_the_route = on_the_route
	if on_the_route:
		_last_on_the_route = _route.steps_along(tile)
		_position = _last_on_the_route
		_off_for = 0.0
	else:
		_off_for += frame.delta()
		_position = _last_on_the_route - maxi(walk_back, 0)
	_keep_the_points(on_the_route)
	if _beside_the_park:
		_off_for = 0.0
		return false
	if on_the_route:
		if _position <= _furthest - BACK_TILES:
			_direction = _route.way_on(tile)
	elif _off_for >= OFF_ROUTE_SECONDS:
		_direction = _way.toward(tile, frame.heading())
	return _armed and _direction != Vector2i.ZERO and not _walks_the_way_of(frame.heading())

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false
	_lowest = _position
	_shown_direction = _direction
	_furthest_against = _along_of(_where)
	_about = SHUT_WAY if not _on_the_route and _streets.is_shut(_tile) else &""

## Keeps her furthest point while armed, her lowest while not, and arms her again by one step the
## right way on the route.
func _keep_the_points(on_the_route: bool) -> void:
	if _armed:
		_furthest = maxi(_furthest, _position)
		return
	_lowest = mini(_lowest, _position)
	if on_the_route and _position > _lowest:
		_armed = true
		_furthest = _position

## Whether her heading lies along the direction the bubble would show.
func _walks_the_way_of(heading: Vector2) -> bool:
	return _direction != Vector2i.ZERO and heading.normalized().dot(Vector2(_direction)) >= ALONG_COSINE

## The coordinate of `point` along the shown arrow, so that a larger one is further the arrow's way.
func _along_of(point: Vector2) -> float:
	return point.dot(Vector2(_shown_direction))
