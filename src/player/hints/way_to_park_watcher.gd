class_name WayToParkWatcher
extends HintWatcher
## **The way to the park**, day 1's first lesson: the bubble goes up when she is still on her doorstep
## `ON_THE_DOORSTEP_SECONDS` into having control, and again when the tutorial park first comes into her
## view, the one moment the picture matches what is on screen; it stops once she is in the park
## (curly-moose #819: a direction to a park on day 1). **Walking the route's way shows nothing at the start**
## (inbox #2043 in dappled-hawk): a thought for a move she already makes is none, and walking any other way
## is the wrong-way bubble's. The route is handed at each walk's start (`begin_walk()`), so a retried day 1
## is counted from the start again. **On a route she has walked before** (`TutorialRoute.is_walked_again()`,
## day 2's) **the start shows nothing**: she is heading for a park she remembers, and the one show a clean
## day 1 leaves belongs to the new park when it comes into view.
##
## **On day 1 the thought carries the slim arrow beside the tree, pointing the route's next step**
## (`TutorialRoute.way_to_park()` from the tile she stands on: the route's own way on, and in its last box and end
## cell the step, tile by tile, that the route's line takes toward the park), at both moments, and **on day 2 the tree
## stands alone**: the first day helps and the second no longer does, so the player is weaned gradually (inbox #2417 in
## golden-raven). **An arrow is true or it is not there** (inbox #1830 in jolly-llama): **the cloud's arrow is the
## route's next step from where she stands, each tick the cloud stands**: where the route turns (at a junction, or in
## the last box from the way across to the way out) it takes the new step's arrow, where there is none (she is off the
## route or in the park) it is the tree alone, and it takes the arrow again where there is one (`stands_again()`), one cloud standing its whole time as it did before the arrow.
## **A cloud that went up with no arrow takes one too** when a step is there, since an arrow true when shown is the
## rule and nothing speaks against it. While she walks the arrow's way along a street it stays.
##
## *Proposed, not asked for*, open to the player's overturn: **those two moments, not every
## junction the route passes**, since a picture with no arrow at a junction where no park is in
## sight says nothing about which way and spends the lesson's shows before she is past the second
## junction (the plainer alternative is the start alone); and the eight seconds, the walking line's seven
## and a beat (the plan's section 5.3).

## How long, in seconds, she must have stood on her doorstep, having control, for the start's thought to go up:
## the walking line's seven seconds and a beat.
const ON_THE_DOORSTEP_SECONDS := 8.0

var _map: CityMap
var _view: VisibleView
var _route: TutorialRoute = null
var _park := Rect2()
var _start_due := false
var _sight_due := false
var _in_the_park := false
## How long she has had control on this walk, in seconds, and where she stood at the first tick of her
## control (her doorstep); whether she has since left it (stepped a tile away), and whether the start's thought is the one
## standing.
var _walked_for := 0.0
var _doorstep := Vector2.INF
var _left_the_doorstep := false
var _start_standing := false
## The route's next step from where she stood at the last tick this watcher was asked (zero on day 2, off the
## route, and where the route has no true step), and the one the standing cloud went up with.
var _direction := Vector2i.ZERO
var _shown_direction := Vector2i.ZERO
## Whether the cloud this watcher put up stands: set when it goes up (`shown()`), cleared when `HintWatch` says it came
## down (`cloud_down()`) and at each walk's start. The watcher asks again for it while it does (`asks()`).
var _stands := false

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
	_walked_for = 0.0
	_doorstep = Vector2.INF
	_left_the_doorstep = false
	_start_standing = false
	_direction = Vector2i.ZERO
	_shown_direction = Vector2i.ZERO
	_stands = false
	if route != null:
		_park = _map.tile_rect_to_world(_map.lattice().block_rect(route.park_block()))

## The route's next step as a way she walks on, on day 1 only; none on day 2, where the tree stands alone.
##
## Overrides HintWatcher.way.
func way() -> ThoughtWay:
	return ThoughtWay.walk(_direction)

## Whether the arrow has stopped being true: the cloud went up with one and the route's next step from where she
## stands is another. Reads what `asks()` worked out this tick.
##
## Overrides HintWatcher.is_over.
func is_over(_frame: HintFrame) -> bool:
	return _shown_direction != Vector2i.ZERO and _direction != _shown_direction

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	var standing := _stands
	_direction = Vector2i.ZERO
	if _route == null:
		return false
	if _in_the_park:
		return standing
	var tile := _map.world_to_tile(frame.position())
	if not _route.is_walked_again():
		_direction = _route.way_to_park(tile)
	if _route.has_in_its_park(tile):
		_in_the_park = true
		return standing
	_watch_the_doorstep(frame)
	return standing or _the_start_is_due() or (_sight_due and _view.sees_any(_park))

## The start's thought is obsolete once she has left her doorstep: she walks on, and the wrong-way bubble
## says whether it is the right way.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(frame: HintFrame) -> bool:
	return _start_standing and (_left_the_doorstep or _is_off_the_doorstep(frame.position()))

## Overrides HintWatcher.shown.
func shown() -> void:
	_stands = true
	_shown_direction = _direction
	_start_standing = _the_start_is_due()
	_start_due = false
	if _view.sees_any(_park):
		_sight_due = false

## **The cloud has come down**, for whatever reason (`HintWatch` says so): it asks nothing again for it.
##
## Overrides HintWatcher.cloud_down.
func cloud_down() -> void:
	_stands = false

## **The cloud takes the arrow of the route's next step from where she stands, each tick it stands**, in place of
## losing it where the step turns: the watcher asks again while its own cloud stands (`asks()`, told by `shown()` and `cloud_down()`), so the cloud carries
## the way it states now (`HintWatch`), the tree alone where there is none and the arrow again where there is one. One
## cloud, one counted show: the thought is not put up again, so nothing is counted or said twice.
##
## Overrides HintWatcher.stands_again.
func stands_again() -> bool:
	_shown_direction = _direction
	return true

## Counts the time she has had control and notes the moment she steps a tile off her doorstep. **Ticks the
## game leads her through are none of it** (`HintFrame.is_led()`: the walk out of her door on days 1 and 2): the
## doorstep is where she stands once control is hers, and the eight seconds count from then.
func _watch_the_doorstep(frame: HintFrame) -> void:
	if frame.is_led():
		return
	if _doorstep == Vector2.INF:
		_doorstep = frame.position()
	_walked_for += frame.delta()
	if _is_off_the_doorstep(frame.position()):
		_left_the_doorstep = true

## Whether `at` is more than a tile from where she stood at the first tick of her control.
func _is_off_the_doorstep(at: Vector2) -> bool:
	return _doorstep != Vector2.INF and at.distance_to(_doorstep) > Tuning.TILE_SIZE

## Whether the start's thought is due: not shown yet, and she has stood on her doorstep for
## `ON_THE_DOORSTEP_SECONDS` of having control.
func _the_start_is_due() -> bool:
	return _start_due and not _left_the_doorstep and _walked_for >= ON_THE_DOORSTEP_SECONDS
