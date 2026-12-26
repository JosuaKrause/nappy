class_name UseZebraWatcher
extends HintWatcher
## **Use the zebra crossing**: when she steps onto the carriageway away from a crossing, the bubble
## shows the crosswalk, when one is within reach of her (`NearestCrossing`; minty-dolphin #834,
## #867). Armed again once she is off the road.
##
## **Not while she already uses it** (inbox #2042 and #2043 in dappled-hawk): on the stripes, or on
## the road headed onto them (stripes within `TOWARD_STRIPES_TILES` along her facing), the bubble does
## not ask, and one that is up is obsolete (`is_obsolete()`) and goes after its second, whether she
## has stepped onto the stripes or on to the sidewalk beyond.
##
## **Not while she crosses as a thought told her to** (`SeenThingWatcher.sent_her_across()`): "I'll cross the street" about a
## dog and "I shouldn't walk in the road" a second later would each undo the other's lesson.
##
## It names no way and carries no sign, but the crosswalk is laid the way the street
## she stands on runs on the screen (`across_the_street()`: the way across that street, up or down for one
## that runs across the screen, left or right for one that runs up it; zero in a junction's box,
## where the crosswalk is laid upright), read from the street's own corridor and never from her
## heading.
##
## **On day 1 it stays down while she is off the tutorial route before she has stood in the park**: going
## the wrong way is answered with the turn-around (`BackToRouteWatcher`) and never with the crosswalk,
## neither before it goes up nor after it comes down (inbox #1951 in mossy-hare), and a show the crosswalk never
## made is not counted against the lesson's. On the route, and from the park on, it asks as it does on
## every other day. *Proposed, not asked for:* off the route the cars of day 1 come back, and the
## bubble about a car is held down all the same; a car closing on her raises the exclamation mark,
## which takes every bubble down. The alternative is the crosswalk showing after the turn-around.

## How many tiles ahead along her facing the stripes are looked for: a carriageway tile this close to
## them, faced, is already the way onto the crosswalk.
const TOWARD_STRIPES_TILES := 4

var _map: CityMap
var _crossings: NearestCrossing
var _armed := true
var _across := Vector2i.ZERO
var _route: TutorialRoute = null
var _stood_in_the_park := false
## The thought that may have sent her across, null where nothing tells her to cross.
var _things: SeenThingWatcher

func _init(map: CityMap, crossings: NearestCrossing, things: SeenThingWatcher = null) -> void:
	_map = map
	_crossings = crossings
	_things = things

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.USE_ZEBRA

## Overrides HintWatcher.pre_empts.
func pre_empts() -> bool:
	return true

## Overrides HintWatcher.begin_walk.
func begin_walk(route: TutorialRoute) -> void:
	_route = route
	_stood_in_the_park = false
	_armed = true

## The way across the street she stands on, as of the last tick this watcher was asked.
##
## Overrides HintWatcher.across_the_street.
func across_the_street() -> Vector2i:
	return _across

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	var tile := _map.world_to_tile(frame.position())
	if _route != null and _route.has_in_its_park(tile):
		_stood_in_the_park = true
	if _map.tile_at(tile) != GameEnums.TileType.ROAD:
		_armed = true
		_across = Vector2i.ZERO
		return false
	var offsets := _map.corridor_offsets(tile)
	_across = Vector2i.ZERO
	if offsets.x >= 0 and offsets.y < 0:
		_across = Vector2i.RIGHT
	elif offsets.y >= 0 and offsets.x < 0:
		_across = Vector2i.DOWN
	if not _armed or _is_going_the_wrong_way(tile) or _heads_for_the_stripes(tile, frame.heading()):
		return false
	if _things != null and _things.sent_her_across(frame):
		return false
	return _crossings.is_near(tile)

## Whether she is off the carriageway, or on it headed onto the stripes: she already crosses where the
## crosswalk is.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(frame: HintFrame) -> bool:
	var tile := _map.world_to_tile(frame.position())
	return _map.tile_at(tile) != GameEnums.TileType.ROAD or _heads_for_the_stripes(tile, frame.heading())

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false

## Whether stripes lie within `TOWARD_STRIPES_TILES` tiles of `tile` along the larger axis of `heading`.
func _heads_for_the_stripes(tile: Vector2i, heading: Vector2) -> bool:
	if heading.length() < 0.5:
		return false
	var step := Vector2i(int(signf(heading.x)), 0) if absf(heading.x) >= absf(heading.y) \
			else Vector2i(0, int(signf(heading.y)))
	for ahead in range(1, TOWARD_STRIPES_TILES + 1):
		if _map.is_crossing(tile + step * ahead):
			return true
	return false

## Whether she is on a day-1 walk off the route's ground before the park: the wrong-way bubble's.
func _is_going_the_wrong_way(tile: Vector2i) -> bool:
	return _route != null and not _stood_in_the_park and not _route.runs_over(tile)
