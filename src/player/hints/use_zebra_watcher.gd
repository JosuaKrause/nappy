class_name UseZebraWatcher
extends HintWatcher
## **Use the zebra crossing**: when she steps onto the carriageway away from a crossing, the bubble
## shows the crosswalk, when one is within reach of her (`NearestCrossing`; minty-dolphin #834,
## #867). Armed again once she is off the road.
##
## It claims no direction of her own and carries no sign, but the crosswalk is laid the way the street
## she stands on runs on the screen (`direction()`: the way across that street, up or down for one
## that runs across the screen, left or right for one that runs up it; zero in a junction's box,
## where the crosswalk is laid upright), read from the street's own corridor and never from her
## heading.

var _map: CityMap
var _crossings: NearestCrossing
var _armed := true
var _across := Vector2i.ZERO

func _init(map: CityMap, crossings: NearestCrossing) -> void:
	_map = map
	_crossings = crossings

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.USE_ZEBRA

## Overrides HintWatcher.begin_walk.
func begin_walk(_route: TutorialRoute) -> void:
	_armed = true

## The way across the street she stands on, as of the last tick this watcher was asked.
##
## Overrides HintWatcher.direction.
func direction() -> Vector2i:
	return _across

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	var tile := _map.world_to_tile(frame.position())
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
	if not _armed:
		return false
	return _crossings.is_near(tile)

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false
